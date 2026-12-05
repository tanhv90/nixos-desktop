{
  lib,
  config,
  pkgs,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.loupe;
in
{
  options.${namespace}.loupe = {
    enable = lib.mkEnableOption "Loupe image viewer";
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ pkgs.loupe ];

    # ~/.config/mimeapps.list is owned by Mandara Studio (Defaults), so it is
    # not linked from the Nix store. Replace only the image associations left
    # behind by the removed COSMIC viewer.
    home.activation.loupeMimeDefaults = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      mimeapps="$HOME/.config/mimeapps.list"
      if [ -f "$mimeapps" ] && ${pkgs.gnugrep}/bin/grep -q 'com\.system76\.CosmicViewer\.desktop' "$mimeapps"; then
        ${pkgs.gnused}/bin/sed -i \
          -e 's|com\.system76\.CosmicViewer\.desktop|org.gnome.Loupe.desktop|g' \
          "$mimeapps"
        echo "loupe: replaced COSMIC image defaults in $mimeapps"
      fi
    '';
  };
}
