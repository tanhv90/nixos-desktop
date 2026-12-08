{
  lib,
  config,
  pkgs,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.rustdesk;
in
{
  options.${namespace}.rustdesk = {
    enable = lib.mkEnableOption "RustDesk root service for Wayland input injection";
  };

  config = lib.mkIf cfg.enable {
    # On Wayland the user `--server` captures the screen through the desktop
    # portal but cannot inject mouse/keyboard: enigo only has a custom device
    # when `setup_uinput()` reaches this root daemon, which is what opens
    # /dev/uinput and serves it over the `_uinput_*` IPC sockets. Without the
    # daemon a direct-IP session is view-only and `--server` logs
    # "Failed to update mouse resolution: No such file or directory".
    #
    # The daemon also owns the per-session `--server` (spawned via `sudo -E`),
    # so the home module must not install its own `--server` unit: both would
    # fight over the same process via `force_stop_server()`.
    systemd.services.rustdesk = {
      description = "RustDesk remote desktop service (uinput input injection)";
      after = [ "network.target" "systemd-user-sessions.service" ];
      wantedBy = [ "multi-user.target" ];

      # `--service` shells out to loginctl, ps, awk and sudo to find and drop
      # to the active seat0 session; keep those independent of the host PATH.
      path = with pkgs; [
        coreutils
        findutils
        gawk
        procps
        sudo
        systemd
      ];

      serviceConfig = {
        Type = "simple";
        ExecStart = "${pkgs.rustdesk-flutter}/bin/rustdesk --service";
        Restart = "on-failure";
        RestartSec = 5;
        LimitNOFILE = 100000;
        # Same latency hints as upstream's unit. `sudo -E` forwards the rest
        # of this environment to the spawned `--server`, except LD_* (see
        # the sessionVariables note below).
        Environment = [
          "PULSE_LATENCY_MSEC=60"
          "PIPEWIRE_LATENCY=1024/48000"
        ];
      };
    };

    # `--service` spawns the session `--server` with `sudo -E`. sudo is
    # setuid, so the dynamic linker strips LD_LIBRARY_PATH before sudo even
    # runs and pam_env fills in the system value instead; the wrapper's
    # /run/opengl-driver/lib never reaches the server and it logs
    # "Cannot load libcuda.so.1", losing NVENC. pam_env is the only channel
    # that survives that, so add the driver directory to the PAM value.
    environment.sessionVariables.LD_LIBRARY_PATH = [ "/run/opengl-driver/lib" ];
  };
}
