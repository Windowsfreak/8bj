{ pkgs, lib, ... }:

let
  rawModel = pkgs.fetchurl {
    url = "https://huggingface.co/Seneelya/harrier-oss-v1-270m-GGUF/resolve/main/harrier-270m-q8_0.gguf";
    hash = "sha256-MMriKIMHxaOZEbusswMxQ4Cu7MiqsxzUoN8JXlTMAqU=";
  };

  # Patch GGUF metadata to match microsoft/harrier-oss-v1-270m's config.json & tokenizer.json:
  # - The community GGUF is tagged `gemma-embedding` (bidirectional attention),
  #   but Harrier is a causal Gemma3TextModel (`use_bidirectional_attention: false`).
  # - Harrier uses `full_attention` with rope_theta=1000000.0 on all 18 layers,
  #   so set `rope.freq_base_swa=1000000.0` and `attention.sliding_window=32768`
  #   to neutralize Gemma 3's default 5:1 local SWA (512 / rope 10000.0).
  # - The community GGUF used `tokenizer.ggml.model=gpt2` + `pre=llama-bpe`, which
  #   applies GPT-2 byte-level encoding to Gemma 3's `▁` vocab (breaking Cyrillic,
  #   Arabic, and space boundaries). Switching to `llama` (SentencePiece) with
  #   `add_space_prefix=false`, `scores`, and `BYTE` token types for `<0x00>..<0xFF>`
  #   restores exact parity with Microsoft's `tokenizer.json`.
  model = pkgs.runCommand "harrier-270m-q8_0-gemma3.gguf" {
    nativeBuildInputs = [ pkgs.python3 ];
  } ''
    python3 - "${rawModel}" "$out" <<'EOF'
    import re, shutil, struct, sys

    src_path, dst_path = sys.argv[1], sys.argv[2]
    sizes = {0: 1, 1: 1, 2: 2, 3: 2, 4: 4, 5: 4, 6: 4, 7: 1, 10: 8, 11: 8, 12: 8}
    byte_tok_re = re.compile(r"^<0x[0-9A-Fa-f]{2}>$")

    def encode_str(s):
        b = s.encode("utf-8")
        return (8, struct.pack("<Q", len(b)) + b)

    replace_kv = {
        "general.architecture": encode_str("gemma3"),
        "gemma3.rope.freq_base_swa": (6, struct.pack("<f", 1000000.0)),
        "gemma3.attention.sliding_window": (4, struct.pack("<I", 32768)),
        "tokenizer.ggml.model": encode_str("llama"),
    }
    drop_kv = {
        "tokenizer.ggml.pre",
        "tokenizer.ggml.merges",
        "tokenizer.ggml.scores",
        "tokenizer.ggml.add_space_prefix",
    }

    with open(src_path, "rb") as f:
        magic = f.read(4)
        assert magic == b"GGUF", f"unexpected magic: {magic!r}"
        ver, n_tensors, n_kv = struct.unpack("<IQQ", f.read(20))

        def read_str():
            return f.read(struct.unpack("<Q", f.read(8))[0])

        def read_raw_val(t):
            if t == 8:
                raw = read_str()
                return struct.pack("<Q", len(raw)) + raw
            if t == 9:
                et, cnt = struct.unpack("<IQ", f.read(12))
                out = bytearray(struct.pack("<IQ", et, cnt))
                if et == 8:
                    for _ in range(cnt):
                        s = read_str()
                        out += struct.pack("<Q", len(s)) + s
                else:
                    out += f.read(cnt * sizes[et])
                return bytes(out)
            return f.read(sizes[t])

        kvs = []
        tokens = []
        token_type_idx = None
        alignment = 32
        replaced = set()
        for _ in range(n_kv):
            k = read_str().decode("utf-8")
            vt = struct.unpack("<I", f.read(4))[0]
            rv = read_raw_val(vt)
            if k == "general.alignment":
                alignment = struct.unpack("<I", rv)[0]
            if k in drop_kv:
                continue
            if k == "tokenizer.ggml.tokens":
                et, cnt = struct.unpack("<IQ", rv[:12])
                assert et == 8
                off = 12
                for _ in range(cnt):
                    slen = struct.unpack("<Q", rv[off:off + 8])[0]
                    off += 8
                    tokens.append(rv[off:off + slen].decode("utf-8", errors="replace"))
                    off += slen
            nk = k.replace("gemma-embedding.", "gemma3.", 1) if k.startswith("gemma-embedding.") else k
            if nk in replace_kv:
                vt, rv = replace_kv[nk]
                replaced.add(nk)
            if nk == "tokenizer.ggml.token_type":
                token_type_idx = len(kvs)
            kvs.append([nk.encode("utf-8"), vt, rv])

        missing = set(replace_kv) - replaced
        assert not missing, f"missing expected GGUF keys: {missing}"
        assert tokens, "missing tokenizer.ggml.tokens"
        assert token_type_idx is not None, "missing tokenizer.ggml.token_type"

        # Mark <0x00>..<0xFF> as GGML token type BYTE (6) for proper byte fallback
        tt_et, tt_cnt = struct.unpack("<IQ", kvs[token_type_idx][2][:12])
        assert tt_et == 5 and tt_cnt == len(tokens)
        ttypes = list(struct.unpack(f"<{tt_cnt}i", kvs[token_type_idx][2][12:]))
        byte_count = 0
        for i, tok in enumerate(tokens):
            if byte_tok_re.match(tok):
                ttypes[i] = 6
                byte_count += 1
        assert byte_count == 256, f"expected 256 byte tokens, found {byte_count}"
        kvs[token_type_idx][2] = struct.pack("<IQ", 5, tt_cnt) + struct.pack(f"<{tt_cnt}i", *ttypes)

        # Add SentencePiece scores matching vocab order and disable implicit space prefix
        n_tok = len(tokens)
        scores_bytes = struct.pack("<IQ", 6, n_tok) + struct.pack(f"<{n_tok}f", *(-float(i) for i in range(n_tok)))
        kvs.append([b"tokenizer.ggml.scores", 9, scores_bytes])
        kvs.append([b"tokenizer.ggml.add_space_prefix", 7, struct.pack("<?", False)])

        ti_start = f.tell()
        for _ in range(n_tensors):
            read_str()
            ndim = struct.unpack("<I", f.read(4))[0]
            f.seek(8 * ndim + 12, 1)
        ti_end = f.tell()
        f.seek(ti_start)
        tensor_infos = f.read(ti_end - ti_start)

        rem = ti_end % alignment
        f.seek(ti_end + ((alignment - rem) if rem else 0))

        with open(dst_path, "wb") as out:
            out.write(b"GGUF")
            out.write(struct.pack("<IQQ", ver, n_tensors, len(kvs)))
            for kb, vt, rv in kvs:
                out.write(struct.pack("<Q", len(kb)) + kb)
                out.write(struct.pack("<I", vt))
                out.write(rv)
            out.write(tensor_infos)
            rem = out.tell() % alignment
            if rem:
                out.write(b"\x00" * (alignment - rem))
            shutil.copyfileobj(f, out, length=8 * 1024 * 1024)
    EOF
  '';

  # Target host CPU: AMD EPYC 9554 (Zen 4, AVX-512 + VNNI + BF16).
  # Disable BLAS: nixpkgs links single-threaded OpenBLAS which takes over at >=32 tokens
  # and dequantizes Q8_0 -> FP32, bypassing multi-threaded AVX-512 VNNI ggml-cpu kernels.
  llamaCpp = (pkgs.llama-cpp.override { blasSupport = false; }).overrideAttrs (old: {
    cmakeFlags =
      (builtins.filter (
        f:
        !(lib.hasPrefix "-DGGML_NATIVE" f)
        && !(lib.hasPrefix "-DGGML_AVX512" f)
        && !(lib.hasPrefix "-DGGML_FMA" f)
        && !(lib.hasPrefix "-DGGML_F16C" f)
      ) (old.cmakeFlags or [ ]))
      ++ [
        (lib.cmakeBool "GGML_NATIVE" false)
        (lib.cmakeBool "GGML_AVX512" true)
        (lib.cmakeBool "GGML_AVX512_VNNI" true)
        (lib.cmakeBool "GGML_AVX512_BF16" true)
        (lib.cmakeBool "GGML_FMA" true)
        (lib.cmakeBool "GGML_F16C" true)
      ];
  });
in
{
  # NOTE: nixos-26.05 uses services.llama-cpp.extraFlags (not .settings).
  # API key secret lives outside /nix/store at /var/config/llama-cpp-api-key (0400 root:root)
  # and is passed to the DynamicUser service via systemd LoadCredential.
  services.llama-cpp = {
    enable = true;
    package = llamaCpp;
    inherit model;
    host = "127.0.0.1";
    port = 8089;
    openFirewall = false;
    extraFlags = [
      "--embeddings"
      "--pooling"
      "last"
      "--ctx-size"
      "1024"
      "--batch-size"
      "1024"
      "--ubatch-size"
      "1024"
      "--parallel"
      "1"
      "--threads"
      "3"
      "--threads-batch"
      "3"
      "--api-key-file"
      "/run/credentials/llama-cpp.service/api-key"
    ];
  };

  systemd.services.llama-cpp.serviceConfig.LoadCredential = [
    "api-key:/var/config/llama-cpp-api-key"
  ];
}
