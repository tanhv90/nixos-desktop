{
  lib,
  config,
  pkgs,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.luciole;
in
{
  options.${namespace}.luciole = {
    enable = lib.mkEnableOption "Luciole file manager";
  };

  config = lib.mkIf cfg.enable {
    # ~/.config/mimeapps.list is owned by Mandara Studio (Defaults), so it is
    # not linked from the Nix store. Replace the directory associations left
    # behind by the removed COSMIC Files app.
    home.activation.lucioleMimeDefaults = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      mimeapps="$HOME/.config/mimeapps.list"
      if [ -f "$mimeapps" ] && ${pkgs.gnugrep}/bin/grep -q 'com\.system76\.CosmicFiles\.desktop' "$mimeapps"; then
        ${pkgs.gnused}/bin/sed -i \
          -e 's|com\.system76\.CosmicFiles\.desktop|dev.noctalia.luciole.desktop|g' \
          "$mimeapps"
        echo "luciole: replaced COSMIC Files defaults in $mimeapps"
      fi
    '';
  };
}
