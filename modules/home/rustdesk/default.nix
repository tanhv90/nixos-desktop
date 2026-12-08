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
    enable = lib.mkEnableOption "RustDesk remote desktop client";
  };

  config = lib.mkIf cfg.enable {
    # GUI/tray only. The session `--server` is spawned by the root
    # `rustdesk --service` unit (modules/nixos/rustdesk), which is also what
    # makes Wayland input work; installing a user unit here would make the two
    # kill each other's server.
    #
    # No override: nixpkgs' rustdesk-flutter already carries the libsodium
    # buildInput that this module used to patch in, and the plain package hits
    # cache.nixos.org instead of rebuilding Flutter + Rust locally.
    home.packages = [ pkgs.rustdesk-flutter ];
  };
}
