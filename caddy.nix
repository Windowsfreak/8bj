{ config, lib, pkgs, ... }:

with lib;

let
  # using pkgs2 to avoid recursive loop with fetchFromGitHub
  # see https://stackoverflow.com/questions/73097604/nixos-how-to-import-some-configuration-from-gitlab-infinite-recursion-encounte
  pkgs2 = (import <nixpkgs> { });
  nix-phps = pkgs2.fetchFromGitHub {
    owner = "fossar";
    repo = "nix-phps";
    rev = "509bc62c91ecf1767b0e0142373d069308cf86c5";
    hash = "sha256-msZIntNplD+UUHXtyT72jE7Znwj/010U4g1Tv8NGpGg";
  };
  phps = import nix-phps;
  unstable = import <nixos-unstable> { config = { allowUnfree = true; }; };
  caddyfileRbh = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    encode zstd gzip
    root * /var/www/rbh

    # Block PHP execution in upload, media, and cache directories
    @uploadPhp path /images/*.php /media/*.php /attachments/*.php /phocadownload/*.php /cache/*.php /tmp/*.php /dokumente/*.php /tpm/*
    respond @uploadPhp "Access denied" 403

    # Block sensitive system files, internal engine code, and legacy XML-RPC
    @forbidden {
      path /configuration.php*
      path /CHANGELOG.php
      path /INSTALL.php
      path /COPYRIGHT.php
      path /CREDITS.php
      path /LICENSE.php
      path /LICENSES.php
      path /htaccess.txt
      path /.htaccess
      path /xmlrpc/*
      path /includes/*.php
      path /libraries/*
      path /language/*
      path /templates/*.php
    }
    respond @forbidden 404

    php_fastcgi unix/${config.services.phpfpm.pools.php5.socket} {
    }
    file_server
  '';
  caddyfileKhf = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    encode zstd gzip
    root * /var/www/kohlhof
    file_server
  '';
  caddyfileAlica = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    encode zstd gzip
    root * /var/www/alica
    @forbidden {
      not path /wp-includes/ms-files.php
      path /wp-admin/includes/*.php
      path /wp-includes/*.php
      path /wp-config.php
      path /wp-content/uploads/*.php
      path /.user.ini
      path /wp-content/debug.log
    }
    respond @forbidden "Access denied" 403

    php_fastcgi localhost:9001 {
      root /var/www/html
    }
    file_server
    @static {
      path *.ico *.css *.js *.gif *.jpg *.jpeg *.png *.svg *.woff *.woff2 *.ttf *.eot
    }
    header @static Cache-Control "public, max-age=31536000, immutable"
    header / {
      X-Frame-Options "SAMEORIGIN"
      X-Content-Type-Options "nosniff"
    }
  '';
  caddyfileListmonk = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    encode zstd gzip
    reverse_proxy * :9000

    handle_errors {
      @wants_json header Accept *application/json*
      @502 expression {http.error.status_code} == 502
      handle @502 {
        root * /var/www/8bj/obj/error
        rewrite @wants_json /502.json
        rewrite * /502.html
        file_server
      }
    }
  '';
  caddyfileEspocrm = ''
    header /* {
      -Server
    }
    header {
      Strict-Transport-Security "max-age=63072000"
      X-Frame-Options "SAMEORIGIN"
      X-Content-Type-Options "nosniff"
      Access-Control-Allow-Methods "POST, GET, PUT, PATCH, DELETE"
    }
    encode zstd gzip
    root * /var/www/espocrm/public
    @forbidden {
      path /data/*
      path /application/*
      path /custom/*
      path /vendor/*
      path /web.config
      path /public/*
    }
    respond @forbidden "Access denied" 403

    @client {
      path /client/*
    }
    handle @client {
      root * /var/www/espocrm
      file_server
    }

    @portal_access {
      path /api/v1/portal-access/*
    }
    handle @portal_access {
      php_fastcgi unix/${config.services.phpfpm.pools.php.socket} {
        root /var/www/espocrm/public
        try_files {path} /api/v1/portal-access/index.php
      }
      file_server
    }

    @apiV1 {
      path /api/v1/*
    }
    handle @apiV1 {
      php_fastcgi unix/${config.services.phpfpm.pools.php.socket} {
        root /var/www/espocrm/public
        try_files {path} /api/v1/index.php
      }
      file_server
    }

    @portal {
      path /portal/*
    }
    handle @portal {
      php_fastcgi unix/${config.services.phpfpm.pools.php.socket} {
        root /var/www/espocrm/public
        try_files {path} /portal/index.php?{query}
      }
      file_server
    }

    handle {
      php_fastcgi unix/${config.services.phpfpm.pools.php.socket} {
        root /var/www/espocrm/public
        try_files {path} {path}/index.php index.php?{path} /index.php?{path}
      }
      file_server
    }
  '';
  caddyfileEspocollin = ''
    header /* {
      -Server
    }
    header {
      Strict-Transport-Security "max-age=63072000"
      X-Frame-Options "SAMEORIGIN"
      X-Content-Type-Options "nosniff"
      Access-Control-Allow-Methods "POST, GET, PUT, PATCH, DELETE"
    }
    encode zstd gzip
    root * /var/www/espocollin/public
    @forbidden {
      path /data/*
      path /application/*
      path /custom/*
      path /vendor/*
      path /web.config
      path /public/*
    }
    respond @forbidden "Access denied" 403

    @client {
      path /client/*
    }
    handle @client {
      root * /var/www/espocollin
      file_server
    }

    @portal_access {
      path /api/v1/portal-access/*
    }
    handle @portal_access {
      php_fastcgi unix/${config.services.phpfpm.pools.php.socket} {
        root /var/www/espocollin/public
        try_files {path} /api/v1/portal-access/index.php
      }
      file_server
    }

    @apiV1 {
      path /api/v1/*
    }
    handle @apiV1 {
      php_fastcgi unix/${config.services.phpfpm.pools.php.socket} {
        root /var/www/espocollin/public
        try_files {path} /api/v1/index.php
      }
      file_server
    }

    @portal {
      path /portal/*
    }
    handle @portal {
      php_fastcgi unix/${config.services.phpfpm.pools.php.socket} {
        root /var/www/espocollin/public
        try_files {path} /portal/index.php?{query}
      }
      file_server
    }

    handle {
      php_fastcgi unix/${config.services.phpfpm.pools.php.socket} {
        root /var/www/espocollin/public
        try_files {path} {path}/index.php index.php?{path} /index.php?{path}
      }
      file_server
    }
  '';
  caddyfileJupyter = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    encode zstd gzip
    reverse_proxy * :38877

    handle_errors {
      @wants_json header Accept *application/json*
      @502 expression {http.error.status_code} == 502
      handle @502 {
        root * /var/www/8bj/obj/error
        rewrite @wants_json /502.json
        rewrite * /502.html
        file_server
      }
    }
  '';
  caddyfileMail = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    encode zstd gzip
    root * ${unstable.snappymail}
    php_fastcgi unix/${config.services.phpfpm.pools.php.socket} {
    }
    file_server
  '';
  caddyfileAzh = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    encode zstd gzip
    reverse_proxy * :8572

    handle_errors {
      @wants_json header Accept *application/json*
      @502 expression {http.error.status_code} == 502
      handle @502 {
        root * /var/www/8bj/obj/error
        rewrite @wants_json /502.json
        rewrite * /502.html
        file_server
      }
    }
  '';
  caddyfileId = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    encode zstd gzip
    root * /var/www/id
    php_fastcgi unix/${config.services.phpfpm.pools.php.socket}
    file_server
  '';
  caddyfileDi = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    header /db/* {
      Cache-Control "public, max-age=2592000, immutable"
    }
    encode zstd gzip
    root * /var/www/di
    file_server
    handle_errors {
      root * /var/www/8bj/obj/error
      @wants_json header Accept *application/json*
      @404 expression {http.error.status_code} == 404
      handle @404 {
        rewrite @wants_json /404.json
        rewrite * /404.html
        file_server
      }
    }
  '';
  caddyfileChangedetection = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    encode zstd gzip
    reverse_proxy * :5000 {
      header_up X-Real-IP {remote_host}
      header_up X-Forwarded-Proto {scheme}
      header_up X-Forwarded-Host {host}
    }

    handle_errors {
      @wants_json header Accept *application/json*
      @502 expression {http.error.status_code} == 502
      handle @502 {
        root * /var/www/8bj/obj/error
        rewrite @wants_json /502.json
        rewrite * /502.html
        file_server
      }
    }
  '';
  caddyfileZoom = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    encode zstd gzip
    reverse_proxy * unix//run/zoom/apiserver.sock

    handle_errors {
      @wants_json header Accept *application/json*
      @502 expression {http.error.status_code} == 502
      handle @502 {
        root * /var/www/8bj/obj/error
        rewrite @wants_json /502.json
        rewrite * /502.html
        file_server
      }
    }
  '';
  caddyfileAurum = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    encode zstd gzip
    root * /var/aurumtax/aurumtax/frontend
    handle /api/* {
      reverse_proxy * unix//run/aurumtax/apiserver.sock
    }
    @phpDir {
      path /php /php/*
    }
    handle @phpDir {
      @notPhp {
        not path_regexp \.php$
      }
      respond @notPhp "Access denied" 403

      php_fastcgi unix/${config.services.phpfpm.pools.php.socket}
    }
    @exportScripts {
      path /export.js /export_pro.js
    }
    header @exportScripts {
      Access-Control-Allow-Origin "https://backoffice.aurum.foundation"
      Access-Control-Allow-Methods "GET, OPTIONS"
      Access-Control-Allow-Headers "Content-Type"
    }
    @staticCode {
      path *.css *.js
    }
    header @staticCode Cache-Control "public, max-age=300, stale-while-revalidate=86400"

    @staticMedia {
      path *.ico *.gif *.jpg *.jpeg *.png *.svg *.webp *.avif *.woff *.woff2 *.ttf *.eot
    }
    header @staticMedia Cache-Control "public, max-age=2592000, stale-while-revalidate=604800"

    @html {
      path *.html /
    }
    header @html Cache-Control "no-cache"

    handle {
      file_server
      try_files {path} /index.html
    }
  '';
  caddyfileAurumPro = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    encode zstd gzip
    root * /var/aurumtax/aurumtax/frontend_pro
    handle /api/* {
      reverse_proxy * unix//run/aurumtax/apiserver.sock
    }
    @phpDir {
      path /php /php/*
    }
    handle @phpDir {
      @notPhp {
        not path_regexp \.php$
      }
      respond @notPhp "Access denied" 403

      php_fastcgi unix/${config.services.phpfpm.pools.php.socket}
    }
    @exportScripts {
      path /export.js /export_pro.js
    }
    header @exportScripts {
      Access-Control-Allow-Origin "https://backoffice.aurum.foundation"
      Access-Control-Allow-Methods "GET, OPTIONS"
      Access-Control-Allow-Headers "Content-Type"
    }
    @staticCode {
      path *.css *.js
    }
    header @staticCode Cache-Control "public, max-age=300, stale-while-revalidate=86400"

    @staticMedia {
      path *.ico *.gif *.jpg *.jpeg *.png *.svg *.webp *.avif *.woff *.woff2 *.ttf *.eot
    }
    header @staticMedia Cache-Control "public, max-age=2592000, stale-while-revalidate=604800"

    @html {
      path *.html /
    }
    header @html Cache-Control "no-cache"

    handle {
      file_server
      try_files {path} /index.html
    }
  '';
  caddyfileTag = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    encode zstd gzip
    root * /var/tagtax/tagtax/frontend
    handle /api/* {
      reverse_proxy * unix//run/tagtax/apiserver.sock
    }
    @phpDir {
      path /php /php/*
    }
    handle @phpDir {
      @notPhp {
        not path_regexp \.php$
      }
      respond @notPhp "Access denied" 403

      php_fastcgi unix/${config.services.phpfpm.pools.php.socket}
    }
    @staticCode {
      path *.css *.js
    }
    header @staticCode Cache-Control "public, max-age=300, stale-while-revalidate=86400"

    @staticMedia {
      path *.ico *.gif *.jpg *.jpeg *.png *.svg *.webp *.avif *.woff *.woff2 *.ttf *.eot
    }
    header @staticMedia Cache-Control "public, max-age=2592000, stale-while-revalidate=604800"

    @html {
      path *.html /
    }
    header @html Cache-Control "no-cache"

    handle {
      file_server
      try_files {path} /index.html
    }
  '';
  caddyfileHype = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    encode zstd gzip
    root * /var/hypetax/hypetax/frontend
    handle /api/* {
      reverse_proxy * unix//run/hypetax/apiserver.sock
    }
    @phpDir {
      path /php /php/*
    }
    handle @phpDir {
      @notPhp {
        not path_regexp \.php$
      }
      respond @notPhp "Access denied" 403

      php_fastcgi unix/${config.services.phpfpm.pools.php.socket}
    }
    @staticCode {
      path *.css *.js
    }
    header @staticCode Cache-Control "public, max-age=300, stale-while-revalidate=86400"

    @staticMedia {
      path *.ico *.gif *.jpg *.jpeg *.png *.svg *.webp *.avif *.woff *.woff2 *.ttf *.eot
    }
    header @staticMedia Cache-Control "public, max-age=2592000, stale-while-revalidate=604800"

    @html {
      path *.html /
    }
    header @html Cache-Control "no-cache"

    handle {
      file_server
      try_files {path} /index.html
    }
  '';
  caddyfileUeb = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    encode zstd gzip
    root * /var/uebtax/uebtax/frontend
    handle /api/* {
      reverse_proxy * unix//run/uebtax/apiserver.sock
    }
    @phpDir {
      path /php /php/*
    }
    handle @phpDir {
      @notPhp {
        not path_regexp \.php$
      }
      respond @notPhp "Access denied" 403

      php_fastcgi unix/${config.services.phpfpm.pools.php.socket}
    }
    @staticCode {
      path *.css *.js
    }
    header @staticCode Cache-Control "public, max-age=300, stale-while-revalidate=86400"

    @staticMedia {
      path *.ico *.gif *.jpg *.jpeg *.png *.svg *.webp *.avif *.woff *.woff2 *.ttf *.eot
    }
    header @staticMedia Cache-Control "public, max-age=2592000, stale-while-revalidate=604800"

    @html {
      path *.html /
    }
    header @html Cache-Control "no-cache"

    handle {
      file_server
      try_files {path} /index.html
    }
  '';
  caddyfilePolar = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    encode zstd gzip
    root * /var/polartax/polartax/frontend
    handle /api/* {
      reverse_proxy * unix//run/polartax/apiserver.sock
    }
    @phpDir {
      path /php /php/*
    }
    handle @phpDir {
      @notPhp {
        not path_regexp \.php$
      }
      respond @notPhp "Access denied" 403

      php_fastcgi unix/${config.services.phpfpm.pools.php.socket}
    }
    @staticCode {
      path *.css *.js
    }
    header @staticCode Cache-Control "public, max-age=300, stale-while-revalidate=86400"

    @staticMedia {
      path *.ico *.gif *.jpg *.jpeg *.png *.svg *.webp *.avif *.woff *.woff2 *.ttf *.eot
    }
    header @staticMedia Cache-Control "public, max-age=2592000, stale-while-revalidate=604800"

    @html {
      path *.html /
    }
    header @html Cache-Control "no-cache"

    handle {
      file_server
      try_files {path} /index.html
    }
  '';
  caddyfileCt3 = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    encode zstd gzip
    root * /var/ct3tax/ct3tax/frontend
    handle /api/* {
      reverse_proxy * unix//run/ct3tax/apiserver.sock
    }
    @phpDir {
      path /php /php/*
    }
    handle @phpDir {
      @notPhp {
        not path_regexp \.php$
      }
      respond @notPhp "Access denied" 403

      php_fastcgi unix/${config.services.phpfpm.pools.php.socket}
    }
    @staticCode {
      path *.css *.js
    }
    header @staticCode Cache-Control "public, max-age=300, stale-while-revalidate=86400"

    @staticMedia {
      path *.ico *.gif *.jpg *.jpeg *.png *.svg *.webp *.avif *.woff *.woff2 *.ttf *.eot
    }
    header @staticMedia Cache-Control "public, max-age=2592000, stale-while-revalidate=604800"

    @html {
      path *.html /
    }
    header @html Cache-Control "no-cache"

    handle {
      file_server
      try_files {path} /index.html
    }
  '';
  caddyfileBeta = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    encode zstd gzip
    root * /var/betax/betax/frontend
    handle /api/* {
      reverse_proxy * unix//run/betax/apiserver.sock
    }
    @phpDir {
      path /php /php/*
    }
    handle @phpDir {
      @notPhp {
        not path_regexp \.php$
      }
      respond @notPhp "Access denied" 403

      php_fastcgi unix/${config.services.phpfpm.pools.php.socket}
    }
    @staticCode {
      path *.css *.js
    }
    header @staticCode Cache-Control "public, max-age=300, stale-while-revalidate=86400"

    @staticMedia {
      path *.ico *.gif *.jpg *.jpeg *.png *.svg *.webp *.avif *.woff *.woff2 *.ttf *.eot
    }
    header @staticMedia Cache-Control "public, max-age=2592000, stale-while-revalidate=604800"

    @html {
      path *.html /
    }
    header @html Cache-Control "no-cache"

    handle {
      file_server
      try_files {path} /index.html
    }
  '';
  caddyfilePredicta = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    encode zstd gzip
    root * /var/predictax/predictax/frontend
    handle /api/* {
      reverse_proxy * unix//run/predictax/apiserver.sock
    }
    @phpDir {
      path /php /php/*
    }
    handle @phpDir {
      @notPhp {
        not path_regexp \.php$
      }
      respond @notPhp "Access denied" 403

      php_fastcgi unix/${config.services.phpfpm.pools.php.socket}
    }
    @staticCode {
      path *.css *.js
    }
    header @staticCode Cache-Control "public, max-age=300, stale-while-revalidate=86400"

    @staticMedia {
      path *.ico *.gif *.jpg *.jpeg *.png *.svg *.webp *.avif *.woff *.woff2 *.ttf *.eot
    }
    header @staticMedia Cache-Control "public, max-age=2592000, stale-while-revalidate=604800"

    @html {
      path *.html /
    }
    header @html Cache-Control "no-cache"

    handle {
      file_server
      try_files {path} /index.html
    }
  '';
  caddyfileTrade = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    encode zstd gzip
    root * /var/trade/trade/frontend
    handle /api/* {
      reverse_proxy * unix//run/trade/apiserver.sock
    }
    handle /r/* {
      reverse_proxy * unix//run/trade/apiserver.sock
    }
    @phpDir {
      path /php /php/*
    }
    handle @phpDir {
      @notPhp {
        not path_regexp \.php$
      }
      respond @notPhp "Access denied" 403

      php_fastcgi unix/${config.services.phpfpm.pools.php.socket}
    }
    @staticCode {
      path *.css *.js
    }
    header @staticCode Cache-Control "public, max-age=300, stale-while-revalidate=86400"

    @staticMedia {
      path *.ico *.gif *.jpg *.jpeg *.png *.svg *.webp *.avif *.woff *.woff2 *.ttf *.eot
    }
    header @staticMedia Cache-Control "public, max-age=2592000, stale-while-revalidate=604800"

    @html {
      path *.html /
    }
    header @html Cache-Control "no-cache"

    handle {
      file_server
      try_files {path} /index.html
    }
  '';
  caddyfileSonic = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    encode zstd gzip
    root * /var/sonic/sonic/frontend
    handle /api/* {
      reverse_proxy * unix//run/sonic/apiserver.sock
    }
    @phpDir {
      path /php /php/*
    }
    handle @phpDir {
      @notPhp {
        not path_regexp \.php$
      }
      respond @notPhp "Access denied" 403

      php_fastcgi unix/${config.services.phpfpm.pools.php.socket}
    }
    @staticCode {
      path *.css *.js
    }
    header @staticCode Cache-Control "public, max-age=300, stale-while-revalidate=86400"

    @staticMedia {
      path *.ico *.gif *.jpg *.jpeg *.png *.svg *.webp *.avif *.woff *.woff2 *.ttf *.eot
    }
    header @staticMedia Cache-Control "public, max-age=2592000, stale-while-revalidate=604800"

    @html {
      path *.html /
    }
    header @html Cache-Control "no-cache"

    handle {
      file_server
      try_files {path} /index.html
    }
  '';
  caddyfileFreellmapi = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    encode zstd gzip
    basic_auth {
      admin $2a$14$GefyxNxDqwaegw1BIIPf5eOjJ9dO77SDz2FNyiJVU1moaqB9f1NxG
    }
    root * /var/freellmapi/freellmapi/client/dist
    handle /api/* {
      reverse_proxy * 127.0.0.1:3001
    }
    handle /v1/* {
      reverse_proxy * 127.0.0.1:3001
    }
    handle {
      file_server
      try_files {path} /index.html
    }
  '';
  caddyfileDawarich = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    encode zstd gzip
    root * ${config.services.dawarich.package}/public
    file_server
    @not_static {
      not file {path}
    }
    reverse_proxy @not_static 127.0.0.1:${toString config.services.dawarich.webPort}
  '';
  caddyfileUponly = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    encode zstd gzip
    handle {
      reverse_proxy * unix//run/uponly/apiserver.sock
    }
  '';
  caddyfileWelldone = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    encode zstd gzip
    reverse_proxy * unix//run/welldone/apiserver.sock {
      flush_interval -1
    }

    handle_errors {
      @wants_json header Accept *application/json*
      @502 expression {http.error.status_code} == 502
      handle @502 {
        root * /var/www/8bj/obj/error
        rewrite @wants_json /502.json
        rewrite * /502.html
        file_server
      }
    }
  '';
  caddyfilePdf = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    encode zstd gzip

    # Define where your folders (e.g., /123456) are stored on disk
    root * /var/www/pdf

    # 1. Catch requests that are NOT already pointing to a .pdf
    @find_pdf {
      not path *.pdf

      # 2. Look for a PDF inside the requested directory. 
      # The [^.] prefix explicitly ignores any files starting with a dot,
      # ensuring we don't accidentally redirect to a hidden file.
      file {
        try_files {path}/[^.]*.pdf
      }
    }

    # 3. If a file is found, issue a redirect to its exact path.
    # {file_match.relative} holds the discovered path (e.g., "/123456/invoice.pdf")
    redir @find_pdf {file_match.relative}

    # 4. Serve the static files
    file_server

    handle_errors {
      root * /var/www/8bj/obj/error
      @wants_json header Accept *application/json*
      @404 expression {http.error.status_code} == 404
      handle @404 {
        rewrite @wants_json /404.json
        rewrite * /404.html
        file_server
      }
    }
  '';
  caddyfileLeben = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    encode zstd gzip
    root * /var/leben/leben/frontend
    handle /api/* {
      reverse_proxy * unix//run/leben/apiserver.sock
    }
    @phpFiles {
      path_regexp \.php$
      path /php /php/*
    }
    handle @phpFiles {
      respond "Access denied" 403
    }
    @staticCode {
      path *.css *.js
    }
    header @staticCode Cache-Control "public, max-age=300, stale-while-revalidate=86400"

    @staticMedia {
      path *.ico *.gif *.jpg *.jpeg *.png *.svg *.webp *.avif *.woff *.woff2 *.ttf *.eot
    }
    header @staticMedia Cache-Control "public, max-age=2592000, stale-while-revalidate=604800"

    @html {
      path *.html /
    }
    header @html Cache-Control "no-cache"

    handle {
      file_server
      try_files {path} /index.html
    }
  '';

  caddyfile = ''
    header /* {
      -Server
    }
    header Strict-Transport-Security max-age=63072000
    encode zstd gzip
    @php not path /obj/* # /**/
    root * /var/www/8bj
    handle /vault/* {
      reverse_proxy * [::1]:16770 {
        header_up X-Real-IP {remote_host}
      }
    }
    handle /api/* { # /**/
      reverse_proxy * unix//run/dpv1/apiserver.sock
    }
    handle /dpv/* { # /**/
      reverse_proxy * unix//run/dpv/apiserver.sock
    }
    handle @php {
      # @keyword {
      #   path_regexp ^/[^\.\/]+$
      #   not file
      # }
      # handle @keyword {
      #   rewrite * /index.php?{path}
      # }
      php_fastcgi unix/${config.services.phpfpm.pools.php.socket} {
        try_files {path} {path}/index.php {path}/index.htm {path}/index.html index.php
      }
      file_server {
        index index.htm index.html
      }
    }
    handle /obj/* { # /**/
      file_server {
        index index.htm index.html
      }
    }
    handle_errors {
      root * /var/www/8bj/obj/error
      @wants_json header Accept *application/json*
      @404 expression {http.error.status_code} == 404
      handle @404 {
        rewrite @wants_json /404.json
        rewrite * /404.html
        file_server
      }
      @502 expression {http.error.status_code} == 502
      handle @502 {
        rewrite @wants_json /502.json
        rewrite * /502.html
        file_server
      }
    }
    # /**/
  '';
in {
  services = {
    caddy = {
      enable = true;
      globalConfig = "";
      logFormat = ''
        output file /var/log/caddy/caddy.log
        level ERROR
      '';
      email = "lazer.erazer@gmail.com";
      virtualHosts."localhost:80" = {
        extraConfig = caddyfile;
      };
      virtualHosts."mail.8bj.de" = {
        extraConfig = caddyfileMail;
      };
      virtualHosts."newsletter.8bj.de" = {
        extraConfig = caddyfileListmonk;
      };
      virtualHosts."espo.8bj.de" = {
        extraConfig = caddyfileEspocrm;
      };
      virtualHosts."alica-reena.de" = {
        extraConfig = caddyfileAlica;
      };
      virtualHosts."lel.kohlhof.org" = {
        extraConfig = caddyfileEspocollin;
      };
      virtualHosts."lab.8bj.de" = {
        extraConfig = caddyfileJupyter;
      };
      virtualHosts."azh.8bj.de" = {
        extraConfig = caddyfileAzh;
      };
      virtualHosts."id.8bj.de" = {
        extraConfig = caddyfileId;
      };
      virtualHosts."di.8bj.de" = {
        extraConfig = caddyfileDi;
      };
      virtualHosts."leben.8bj.de" = {
        extraConfig = caddyfileLeben;
      };
      virtualHosts."monitor.8bj.de" = {
        extraConfig = caddyfileChangedetection;
      };
      virtualHosts."zoom.8bj.de" = {
        extraConfig = caddyfileZoom;
      };
      virtualHosts."aurumtax.8bj.de" = {
        extraConfig = caddyfileAurum;
      };
      virtualHosts."aurumtaxpro.8bj.de" = {
        extraConfig = caddyfileAurumPro;
      };
      virtualHosts."tagtax.8bj.de" = {
        extraConfig = caddyfileTag;
      };
      virtualHosts."hypetax.8bj.de" = {
        extraConfig = caddyfileHype;
      };
      virtualHosts."uponly.8bj.de" = {
        extraConfig = caddyfileUponly;
      };
      virtualHosts."pdf.8bj.de" = {
        extraConfig = caddyfilePdf;
      };
      virtualHosts."uebtax.8bj.de" = {
        extraConfig = caddyfileUeb;
      };
      virtualHosts."polartax.8bj.de" = {
        extraConfig = caddyfilePolar;
      };
      virtualHosts."ct3tax.8bj.de" = {
        extraConfig = caddyfileCt3;
      };
      virtualHosts."betax.8bj.de" = {
        extraConfig = caddyfileBeta;
      };
      virtualHosts."predictax.8bj.de" = {
        extraConfig = caddyfilePredicta;
      };
      virtualHosts."trade.8bj.de" = {
        extraConfig = caddyfileTrade;
      };
      virtualHosts."sonic.8bj.de" = {
        extraConfig = caddyfileSonic;
      };
      virtualHosts."llm.8bj.de" = {
        extraConfig = caddyfileFreellmapi;
      };
      virtualHosts."dawarich.8bj.de" = {
        extraConfig = caddyfileDawarich;
      };

      virtualHosts."8bj.de" = {
        serverAliases = [ "windowsfreak.de" "www.8bj.de" "www.windowsfreak.de" ];
        extraConfig = caddyfile;
      };
      virtualHosts."rasselbande-horn.de" = {
        serverAliases = [ "www.rasselbande-horn.de" "rbh.8bj.de" ];
        extraConfig = caddyfileRbh;
      };
      virtualHosts."kohlhof.org" = {
        serverAliases = [ "www.kohlhof.org" "kohlhof.8bj.de" ];
        extraConfig = caddyfileKhf;
      };
      virtualHosts."welldone.kohlhof.org" = {
        extraConfig = caddyfileWelldone;
      };
    };
    phpfpm = {
      phpOptions = ''
        output_buffering = "0";
        short_open_tag = "Off";
        expose_php = "Off";
        error_reporting = "E_ALL & ~E_DEPRECATED & ~E_STRICT";
        display_errors = "stderr";
        log_errors = true;
        error_log = "/var/log/php/php.log";
        ; Mitigate CVE-2026-109618 & CVE-2026-109619
        session.upload_progress.enabled = 0
        session.use_strict_mode = 1
        upload_max_filesize = "512M";
        post_max_size = "512M";
        memory_limit = "512M";
        max_execution_time = "180";
        max_input_time = "180";
        opcache.enable_cli = "1";
        opcache.interned_strings_buffer = "32";
        opcache.max_accelerated_files = "10000";
        opcache.memory_consumption = "128";
        opcache.revalidate_freq = "1";
        opcache.fast_shutdown = "1";
        openssl.cafile = "/etc/ssl/certs/ca-certificates.crt";
        catch_workers_output = "yes";
      '';
      pools = {
        php = {
          user = "php";
          group = "php";
          settings = {
            "listen.owner" = config.services.caddy.user;
            "listen.group" = config.services.caddy.group;
            "php_admin_flag[session.upload_progress.enabled]" = "off";
            "php_admin_flag[session.use_strict_mode]" = "on";
            "pm" = "dynamic";
            "pm.max_children" = 32;
            "pm.max_requests" = 500;
            "pm.start_servers" = 2;
            "pm.min_spare_servers" = 2;
            "pm.max_spare_servers" = 5;
          };
        };
        php5 = {
          phpPackage = phps.packages.${builtins.currentSystem}.php56;
          user = "rbh";
          group = "rbh";
          settings = {
            "listen.owner" = config.services.caddy.user;
            "listen.group" = config.services.caddy.group;
            "php_admin_flag[session.upload_progress.enabled]" = "off";
            "php_admin_flag[session.use_strict_mode]" = "on";
            "pm" = "dynamic";
            "pm.max_children" = 32;
            "pm.max_requests" = 500;
            "pm.start_servers" = 2;
            "pm.min_spare_servers" = 2;
            "pm.max_spare_servers" = 5;
          };
        };
      };
    };
  };
  systemd.services.phpfpm-php5 = {
    serviceConfig = {
      ProtectSystem = lib.mkForce "strict";
      ProtectHome = true;
      PrivateTmp = true;
      NoNewPrivileges = true;
      ReadWritePaths = [
        "/var/www/rbh/cache"
        "/var/www/rbh/tmp"
        "/var/www/rbh/images/stories"
        "/var/www/rbh/attachments"
        "/var/log/php"
        "/run/phpfpm"
      ];
      InaccessiblePaths = [
        "/var/config"
        "/var/www/pdf"
        "/var/www/alica"
        "/var/www/espocrm"
        "/var/www/espocollin"
        "/var/www/8bj"
        "/var/www/kohlhof"
        "/var/www/leben"
        "/etc/nixos"
        "/root"
        "/home"
      ];
    };
  };
  systemd.services.espocrm-cron = {
    description = "Run EspoCRM cron tasks";
    after = [ "network.target" ];
    serviceConfig = {
      Type = "exec";
      ExecStart = lib.concatStringsSep " " [
        (lib.getExe config.services.phpfpm.phpPackage)
        "-f"
        "/var/www/espocrm/cron.php"
      ];
      WorkingDirectory = "/var/www/espocrm/";
      User = config.services.caddy.user;
      Group = config.services.caddy.group;
      StandardOutput = "null";  # Equivalent to > /dev/null
      StandardError = "null";   # Equivalent to 2>&1
    };
  };

  systemd.timers.espocrm-cron = {
    description = "Run EspoCRM cron tasks every minute";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "1min";
      OnUnitActiveSec = "1min";
      Unit = "espocrm-cron.service";
    };
  };

  systemd.services.espocollin-cron = {
      description = "Run EspoCRM cron tasks";
      after = [ "network.target" ];
      serviceConfig = {
        Type = "exec";
        ExecStart = lib.concatStringsSep " " [
          (lib.getExe config.services.phpfpm.phpPackage)
          "-f"
          "/var/www/espocollin/cron.php"
        ];
        WorkingDirectory = "/var/www/espocollin/";
        User = config.services.caddy.user;
        Group = config.services.caddy.group;
        StandardOutput = "null";  # Equivalent to > /dev/null
        StandardError = "null";   # Equivalent to 2>&1
      };
    };

    systemd.timers.espocollin-cron = {
      description = "Run EspoCollin cron tasks every minute";
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnBootSec = "1min";
        OnUnitActiveSec = "1min";
        Unit = "espocollin-cron.service";
      };
    };
}
