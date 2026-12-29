{ pkgs, lib, ... }:

let
  model = pkgs.fetchurl {
    url = "https://huggingface.co/Seneelya/harrier-oss-v1-270m-GGUF/resolve/main/harrier-270m-q8_0.gguf";
    hash = "sha256-MMriKIMHxaOZEbusswMxQ4Cu7MiqsxzUoN8JXlTMAqU=";
  };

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
