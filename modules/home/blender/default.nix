{
  lib,
  config,
  pkgs,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.blender;
in
{
  options.${namespace}.blender = {
    enable = lib.mkEnableOption "Blender 3D creation suite";
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ pkgs.blender ];
  };
}
