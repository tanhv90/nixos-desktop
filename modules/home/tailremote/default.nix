{
  lib,
  config,
  pkgs,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.tailremote;
  tailremote = pkgs.callPackage ./package.nix { };
in
{
  options.${namespace}.tailremote = {
    enable = lib.mkEnableOption "TailRemote host";
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ tailremote ];

    systemd.user.services.tailremote-host = {
      Unit = {
        Description = "TailRemote Host";
        Documentation = "https://github.com/LewisOrton/tailremote";
        After = [
          "graphical-session.target"
          "pipewire.service"
          "wireplumber.service"
        ];
        PartOf = [ "graphical-session.target" ];
      };
      Service = {
        Type = "simple";
        ExecStart = "${tailremote}/bin/tailremote up";
        Restart = "on-failure";
        RestartSec = 3;
        TimeoutStopSec = 5;
        NoNewPrivileges = true;
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };
  };
}
