{ config, pkgs, lib, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./network.nix
    ./boot.nix
    ./caddy.nix
    ./factorio.nix
    ./users.nix
    ./mailserver.nix
    ./minecraft.nix
    ./nextcloudCaddy.nix
    ./dpv-api.nix
    ./aurum-api.nix
    ./tagtax-api.nix
    ./hypetax-api.nix
    ./uebtax-api.nix
    ./polartax-api.nix
    ./ct3tax-api.nix
    ./betax-api.nix
    ./predictax-api.nix
    ./trade-api.nix
    ./sonic-api.nix
    ./leben-api.nix
    ./freellmapi.nix
    ./llama-cpp.nix
    ./dawarich.nix
    ./uponly-api.nix
    ./backup.nix

    ./paranoia.nix
  ];

  boot.kernelParams = [ "kvm.ignore_msrs=1" ];
  virtualisation = {
    docker = {
      enable = true;
      rootless = {
        enable = true;
        setSocketVariable = true;
      };
    };
    oci-containers = {
      backend = "docker";
      containers = {
        arangodb = {
          image = "arangodb:3.12";
          ports = [ "127.0.0.1:8529:8529" ];
          volumes = [
            "/var/db/arangodb:/var/lib/arangodb3"
          ];
          environment = {
            # ARANGO_NO_AUTH = "1";
          };
        };
        jupyterLab = {
          autoStart = true;
          image = "quay.io/jupyter/datascience-notebook";
          volumes = [ "/srv/jupyter/home:/home/jovyan" ];
          ports = [ "127.0.0.1:38877:8888" ];
        };
        alica = {
          autoStart = true;
          image = "wordpress:php8.3-fpm-alpine";
          volumes = [
            "/var/www/alica:/var/www/html"
            "/run/mysqld/mysqld.sock:/run/mysqld/mysqld.sock"
            "/run/redis-alica:/run/redis"
            "/var/config/alica:/var/config/wordpress"
            "/var/config/alica/security.ini:/usr/local/etc/php/conf.d/security.ini"
          ];
          ports = [ "127.0.0.1:9001:9000" ];
          environment = {
            WORDPRESS_DB_HOST = "localhost:/run/mysqld/mysqld.sock";
            WORDPRESS_DB_USER = "alica";
            WORDPRESS_DB_NAME = "alica";
            WORDPRESS_DB_PASSWORD_FILE = "/var/config/wordpress/db-password";
            WORDPRESS_CONFIG_EXTRA = "define('FS_METHOD', 'direct');";
          };
        };
        espocrm = {
          autoStart = true;
          image = "espocrm/espocrm:fpm-alpine";
          volumes = [ "/var/www/espocrm:/var/www/html" "/run/mysqld/mysqld.sock:/run/mysqld/mysqld.sock" ];
          environment = {
            ESPOCRM_SITE_URL = "https://espo.8bj.de/";
          };
        };
        espocollin = {
          autoStart = true;
          image = "espocrm/espocrm:fpm-alpine";
          volumes = [ "/var/www/espocollin:/var/www/html" "/run/mysqld/mysqld.sock:/run/mysqld/mysqld.sock" ];
          environment = {
            ESPOCRM_SITE_URL = "https://lel.kohlhof.org/";
          };
        };
        selenium-chrome = {
          autoStart = true;
          image = "selenium/standalone-chrome:latest";
          ports = [ "127.0.0.1:4444:4444" ];
          environment = {
            SCREEN_WIDTH = "1920";
            SCREEN_HEIGHT = "1080";
            SCREEN_DEPTH = "24";
          };
          extraOptions = [
            "--shm-size=2g"
          ];
        };
        changedetection = {
          autoStart = true;
          image = "dgtlmoon/changedetection.io:latest";
          ports = [ "127.0.0.1:5000:5000" ];
          volumes = [ "/var/lib/changedetection:/datastore" ];
          environment = {
            WEBDRIVER_URL = "http://selenium-chrome:4444/wd/hub";
            USE_X_SETTINGS = "1";  # Wichtig für Reverse Proxy
            BASE_URL = "https://monitor.8bj.de";  # Deine Domain
          };
          dependsOn = [ "selenium-chrome" ];
        };
        byparr = {
          image = "ghcr.io/thephaseless/byparr:latest";
          ports = [ "127.0.0.1:8191:8191" ];
          environment = {
            LOG_LEVEL = "INFO";
          };
          extraOptions = [ "--memory=1500m" ];
        };
        welldone = {
          autoStart = true;
          image = "ghcr.io/keule-cj/welldone:latest";
          volumes = [
            "/run/welldone:/run/app"
            "/var/lib/welldone:/data"
          ];
          environment = {
            UNIX = "/run/app/apiserver.sock";
            DATA_DIR = "/data";
          };
          environmentFiles = [
            "/var/config/welldone.env"
          ];
          extraOptions = [
            "--pull=always"
            "--network=none"
            "--user=10001:10001"
            "--cap-drop=ALL"
            "--security-opt=no-new-privileges:true"
            "--read-only"
            "--tmpfs=/tmp:rw,noexec,nosuid,size=16m"
            "--memory=128m"
            "--cpus=0.5"
            "--pids-limit=64"
          ];
        };
      };
    };
  };

  documentation.nixos.enable = false;

  # Packages
  environment.systemPackages = with pkgs; [
    git
    curl
    wget
    php
    pkgs.snappymail
    chromium
    python3Packages.weasyprint
  ];

  # Services
  services = {
    fail2ban = {
      enable = true;
      bantime = "70m";
      maxretry = 3;
      ignoreIP = [ "ddns.8bj.de" ];
    };
    listmonk = {
      enable = true;
      database = {
        createLocally = true;
      };
      secretFile = "/var/config/listmonk-secrets.ini";
    };
    mysql = {
      enable = true;
      package = pkgs.mariadb;
      dataDir = "/var/lib/mysql";
    };
    nextcloudCaddy = {
      enable = true;
      configureRedis = true;
      package = pkgs.nextcloud33;
      hostName = "localhost";
      https = false;
      database.createLocally = true;
      config = {
        adminpassFile = "/var/config/nextcloud-admin-pass.txt";
        dbtype = "pgsql";
        dbname = "nextcloud";
        dbuser = "nextcloud";
      };
      settings = {
        serverid = "nc-8bj-1";
        mail_smtpmode = "sendmail";
        mail_sendmailmode = "pipe";
        enabledPreviewProviders = [
          "OC\\Preview\\BMP"
          "OC\\Preview\\GIF"
          "OC\\Preview\\JPEG"
          "OC\\Preview\\Krita"
          "OC\\Preview\\MarkDown"
          "OC\\Preview\\MP3"
          "OC\\Preview\\OpenDocument"
          "OC\\Preview\\PNG"
          "OC\\Preview\\TXT"
          "OC\\Preview\\XBitmap"
          "OC\\Preview\\HEIC"
        ];
      };
      maxUploadSize = "1G";
      secretFile = "/var/config/nextcloud-secrets.json";
    };
    ntp.enable = false;
    openssh = {
      enable = true;
      settings.PasswordAuthentication = false;
    };
    postgresql = {
      package = pkgs.postgresql_17;
      extensions = ps: [
        ps.pgvector
      ];
      authentication = ''
        # "local" is for Unix domain socket connections only
        local   all             all                                     trust
        # IPv4 local connections:
        host    all             all             127.0.0.1/32            trust
        # IPv6 local connections:
        host    all             all             ::1/128                 trust
        # Docker connections:
        host    all             all             172.16.0.0/12           md5
        # Allow replication connections from localhost, by a user with the
        # replication privilege.
        local   replication     all                                     trust
        host    replication     all             127.0.0.1/32            trust
        host    replication     all             ::1/128                 trust
        host    replication     all             172.17.0.0/24           md5
      '';
      settings = {
        listen_addresses = lib.mkForce "localhost,172.17.0.1";
      };
    };
    redis.servers = {
      nextcloud = {
        requirePassFile = "/var/config/redis-password.txt";
      };
      alica = {
        enable = true;
        user = "www-data";
        unixSocket = "/run/redis-alica/redis.sock";
        requirePassFile = "/var/config/redis-alica-password.txt";
      };
    };
    timesyncd = {
      enable = true;
      servers = [
        "0.de.pool.ntp.org"
        "1.de.pool.ntp.org"
        "2.de.pool.ntp.org"
        "3.de.pool.ntp.org"
      ];
    };
    vaultwarden = {
      enable = true;
      dbBackend = "postgresql";
      environmentFile = "/var/config/vaultwarden.env";
      config = {
        ROCKET_ADDRESS = "::1";
        ROCKET_PORT = 16770;
      };
    };
  };
  systemd.tmpfiles.rules = [
    "d /var/lib/changedetection 0755 root root - -"
    "d /run/aurumtax 0755 aurumtax aurumtax - -"
    "d /run/tagtax 0755 tagtax tagtax - -"
    "d /run/hypetax 0755 hypetax hypetax - -"
    "d /run/uebtax 0755 uebtax uebtax - -"
    "d /run/polartax 0755 polartax polartax - -"
    "d /run/ct3tax 0755 ct3tax ct3tax - -"
    "d /run/betax 0755 betax betax - -"
    "d /run/predictax 0755 predictax predictax - -"
    "d /run/trade 0755 trade trade - -"
    "d /run/sonic 0755 sonic sonic - -"
    "d /run/leben 0755 leben leben - -"
    "d /run/uponly 0755 uponly uponly - -"

    "d /run/dpv 0755 dpv dpv - -"
    "d /run/dpv1 0755 dpv dpv - -"
    "d /run/dpv2 0755 dpv dpv - -"
    "d /run/zoom 0755 dpv dpv - -"
    "d /run/welldone 0755 10001 10001 - -"
    "d /var/lib/welldone 0750 10001 10001 - -"
  ];
  systemd.services.docker-welldone.serviceConfig.Restart = lib.mkForce "always";
  system = {
    autoUpgrade = {
      enable = true;
      allowReboot = true;
    };
    stateVersion="23.11";
  };
}
