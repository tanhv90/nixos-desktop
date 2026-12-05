{
  lib,
  config,
  pkgs,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.text-editor;
in
{
  options.${namespace}.text-editor = {
    enable = lib.mkEnableOption "GNOME Text Editor";
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ pkgs.gnome-text-editor ];

    # ~/.config/mimeapps.list is owned by Mandara Studio (Defaults), so it is
    # not linked from the Nix store. Replace only the text associations left
    # behind by the removed COSMIC editor.
    home.activation.textEditorMimeDefaults = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      mimeapps="$HOME/.config/mimeapps.list"
      if [ -f "$mimeapps" ] && ${pkgs.gnugrep}/bin/grep -q 'com\.system76\.CosmicEdit\.desktop' "$mimeapps"; then
        ${pkgs.gnused}/bin/sed -i \
          -e 's|com\.system76\.CosmicEdit\.desktop|org.gnome.TextEditor.desktop|g' \
          "$mimeapps"
        echo "text-editor: replaced COSMIC text defaults in $mimeapps"
      fi
    '';
  };
}
