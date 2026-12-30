{ config, pkgs, ... }:

let
  sshkey = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQC3Zi67clqatwzcqIpTx+xeaG4lh2F8fNvEkTIooKxwTT5B6bHkxJY2p0mhLJROLrzl0bMR/a33ZJEWkbsdPJ6ibZ3r7sHJUUgm8boq/V2y1sCooPFQusV9sKo0zfdkiguLxzQWzg0jsMIKogwTOSNa2wFZkIlNOVeqW/uO7V+0TACjQUkR0Keon5C/GA2aERF5ZSuqpYdKtkTl2YtWzSDsgQsg42ioNY1hzEoYwcaiJ29meya8OEbepXYOmFfHJmkljfdB8h27LYonLqNx3XWbJ2ESEW5mvxql8y5E0J68Pf0glxD120LyUleJtER5zPBUBHkET7b36FpIiUFb3XguA4W42dRtRRdFvWvwvxpxDHakWKDwYyE8y51YdxEYb78v0otZCx4NZDNsoDu84tS/17lkUyeX3xv4Zc8CYEqp0O69F2X2MOds6aFL3TQHI1Ysc6u+13tPI2JdzPZ1kfQtGHwLaC9szEwVgAvpbx8aLLy8tM2BA2EmpHXRci38j2lkz/32QTkjaITTLnOJEpJkVgjR+WCHFI3CvXDDzjL/UPfp+uFNrkoFNVll2ITFUUEqRnKL9n2aKp3RrT7uCVIupnsWcCGtssTtgUPYxmwBgd47K3o/3W98lIJCbXWP7KaLVEK45eJWwxiBNAhq4bz72IOljyEV4+rIIcMjkOXa+Q== bjoern";
in
{
  imports = [
  ];

  security.sudo.wheelNeedsPassword = false;
  security.doas = {
    enable = true;
    extraConfig = ''
      permit nopass dpv as root cmd /run/current-system/sw/bin/systemctl args restart dovecot.service
      permit nopass dpv as root cmd /run/current-system/sw/bin/systemctl args restart postfix-setup.service
      permit nopass dpv as root cmd /run/current-system/sw/bin/systemctl args restart postfix.service
      permit nopass dpv as root cmd /run/current-system/sw/bin/systemctl args restart docker-welldone.service
    '';
  };

  # Users
  users.groups = {
    arango = {};
    dpv = {};
    aurumtax = {};
    tagtax = {};
    hypetax = {};
    uebtax = {};
    polartax = {};
    ct3tax = {};
    betax = {};
    predictax = {};
    trade = {};
    sonic = {};
    leben = {};
    freellmapi = {};
    uponly = {};

    bjoern = {};
    php = {};
    rbh = {};
    minecraft = {};
    pdfwriters = {};
    www-data = {
      gid = 82;
    };
  };
  users.users = {
    caddy = {
      isSystemUser = true;
      home = "/var/lib/caddy";
      extraGroups = ["pdfwriters"];
    };
    dpv = {
      isSystemUser = true;
      home = "/var/dpv";
      group = "dpv";
      extraGroups = ["systemd-journal"];
    };
    freellmapi = {
      isSystemUser = true;
      home = "/var/freellmapi";
      group = "freellmapi";
    };
    aurumtax = {
      isSystemUser = true;
      home = "/var/aurumtax";
      group = "aurumtax";
      extraGroups = ["pdfwriters"];
    };
    tagtax = {
      isSystemUser = true;
      home = "/var/tagtax";
      group = "tagtax";
      extraGroups = ["pdfwriters"];
    };
    hypetax = {
      isSystemUser = true;
      home = "/var/hypetax";
      group = "hypetax";
      extraGroups = ["pdfwriters"];
    };
    uebtax = {
      isSystemUser = true;
      home = "/var/uebtax";
      group = "uebtax";
      extraGroups = ["pdfwriters"];
    };
    polartax = {
      isSystemUser = true;
      home = "/var/polartax";
      group = "polartax";
      extraGroups = ["pdfwriters"];
    };
    ct3tax = {
      isSystemUser = true;
      home = "/var/ct3tax";
      group = "ct3tax";
      extraGroups = ["pdfwriters"];
    };
    betax = {
      isSystemUser = true;
      home = "/var/betax";
      group = "betax";
      extraGroups = ["pdfwriters"];
    };
    predictax = {
      isSystemUser = true;
      home = "/var/predictax";
      group = "predictax";
      extraGroups = ["pdfwriters"];
    };
    trade = {
      isSystemUser = true;
      home = "/var/trade";
      group = "trade";
      extraGroups = ["pdfwriters"];
    };
    sonic = {
      isSystemUser = true;
      home = "/var/sonic";
      group = "sonic";
      packages = with pkgs; [
        nodejs
        chromium
      ];
    };
    leben = {
      isSystemUser = true;
      home = "/var/leben";
      group = "leben";
      packages = with pkgs; [
        imagemagick
        libwebp
      ];
    };
    uponly = {
      isSystemUser = true;
      home = "/var/uponly";
      group = "uponly";
    };

    mysql = {
      isSystemUser = true;
      home = "/var/lib/mysql";
    };
    bjoern = {
      isNormalUser = true;
      group = "bjoern";
      extraGroups = ["wheel" "docker"]; # Allows sudo
      openssh.authorizedKeys.keys = [
        sshkey
      ];
    };
    php = {
      isSystemUser = true;
      home = "/var/www";
      group = "php";
    };
    rbh = {
      isSystemUser = true;
      home = "/var/www/rbh";
      group = "rbh";
    };
    minecraft = {
      isSystemUser = true;
      home = "/var/lib/minecraft";
      group = "minecraft";
    };
    www-data = {
      isSystemUser = true;
      group = "www-data";
      uid = 82;
    };
  };
}