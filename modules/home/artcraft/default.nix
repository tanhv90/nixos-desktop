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
    # not linked from the Nix store. Replace only the PDF association left
    # behind by the removed COSMIC reader; images and text are handled by the
    # loupe and text-editor modules.
    home.activation.artcraftMimeDefaults = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      mimeapps="$HOME/.config/mimeapps.list"
      if [ -f "$mimeapps" ] && ${pkgs.gnugrep}/bin/grep -q 'com\.system76\.CosmicReader\.desktop' "$mimeapps"; then
        ${pkgs.gnused}/bin/sed -i \
          -e 's|com\.system76\.CosmicReader\.desktop|ai.storyteller.pdfcraft.desktop|g' \
          "$mimeapps"
        echo "artcraft: replaced COSMIC PDF defaults in $mimeapps"
      fi
    '';
  };
}
