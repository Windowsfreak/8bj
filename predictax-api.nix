{ pkgs, ... }:
{
  systemd.services.predictax = {
    wantedBy = [ "multi-user.target" ];
    after = [ "network.target" "arangodb.service" ];
    script = ''
      export UNIX=/run/predictax/apiserver.sock
      exec /var/predictax/predictax/build/predictax-saas config.yml
    '';
    serviceConfig = {
      WorkingDirectory = "/var/predictax/predictax";
      RuntimeDirectory = "predictax";
      User = "predictax";
      Group = "predictax";
      Restart = "always";
      PrivateTmp = true;
      ProtectSystem = "full";
    };
  };
}
