{
  lib,
  config,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.appimage;
in
{
  options.${namespace}.appimage = {
    enable = lib.mkEnableOption "AppImage support (binfmt_misc: double-click / ./app.AppImage just works)";
  };

  config = lib.mkIf cfg.enable {
    programs.appimage = {
      enable = true; # installs appimage-run
      binfmt = true; # kernel runs *.AppImage through appimage-run transparently
    };
  };
}
