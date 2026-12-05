{
  lib,
  config,
  pkgs,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.artcraft;
in
{
  options.${namespace}.artcraft = {
    enable = lib.mkEnableOption "ArtCraft PhotoCraft and PdfCraft";
  };

  config = lib.mkIf cfg.enable {
    home.packages = [
      pkgs.photocraft
      pkgs.pdfcraft
    ];

    # ~/.config/mimeapps.list is owned by Mandara Studio (Defaults), so it is
    # not linked from the Nix store. Replace only the associations left
    # behind by the removed COSMIC apps; leave every other choice alone.
    home.activation.artcraftMimeDefaults = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      mimeapps="$HOME/.config/mimeapps.list"
      if [ -f "$mimeapps" ] && ${pkgs.gnugrep}/bin/grep -qE 'com\.system76\.Cosmic(Viewer|Reader|Edit)\.desktop' "$mimeapps"; then
        ${pkgs.gnused}/bin/sed -i \
          -e 's|com\.system76\.CosmicViewer\.desktop|ai.storyteller.photocraft.desktop|g' \
          -e 's|com\.system76\.CosmicReader\.desktop|ai.storyteller.pdfcraft.desktop|g' \
          -e 's|com\.system76\.CosmicEdit\.desktop|code.desktop|g' \
          "$mimeapps"
        echo "artcraft: replaced COSMIC MIME defaults in $mimeapps"
      fi
    '';
  };
}
