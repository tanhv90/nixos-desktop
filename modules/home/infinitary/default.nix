{
  lib,
  config,
  pkgs,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.infinitary;
  infinitary = pkgs.callPackage ./package.nix { };
in
{
  options.${namespace}.infinitary = {
    enable = lib.mkEnableOption "Infinitary AI studio";
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ infinitary ];
  };
}
