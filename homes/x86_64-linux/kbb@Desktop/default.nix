# Home configuration for kbb on Desktop
{ config, pkgs, ... }:
{
  # Enable modules
  kbb = {
    fish.enable = true;
    zsh.enable = false; # temporarily disabled in favor of fish
    starship.enable = true;
    zellij.enable = true;
    herdr.enable = true;
    wezterm.enable = true;
    fastfetch.enable = true;
    vscode.enable = true;
    git.enable = true;
    browsers.enable = true;
    ai-tools = {
      enable = true;
      droid.enable = true;
      pi.enable = true;
      antigravity-cli.enable = true;
      dsh.enable = true;
      omp.enable = false; # temporarily disabled
      hermes-agent.enable = true;
      orca.enable = true;
      grok.enable = true;
      claude-desktop.enable = true;
      claude-code.enable = true;
      daemon = {
        # Disabled: the daemon fails without a registered computer and
        # restart-looped every 5s.
        enable = false;
        remoteAccess = true;
      };
    };
    telegram.enable = true;
    _1password.enable = true;
    mpv.enable = true;
    obs.enable = true;
    lazydocker.enable = true;
    nodejs.enable = true;
    python.enable = true;
    cli-tools.enable = true;
    direnv.enable = true;
    yazi.enable = true;
    helix.enable = true;
    onlyoffice.enable = true;
    calibre.enable = true;
    blender.enable = true;
    artcraft.enable = true;
    infinitary.enable = true;
    loupe.enable = true;
    luciole.enable = true;
    text-editor.enable = true;
    rustdesk.enable = true;
    tailremote.enable = true;
    mandara = {
      enable = true;
      # Started by Umbriel's autostart (modules/home/umbriel) instead of a
      # systemd unit, so it lives in the compositor's own session scope.
      systemd = false;
    };
    umbriel.enable = true;
    discord.enable = true;
    proton-vpn.enable = true;
    opencode = {
      enable = true;
      port = 12121;
      hostname = "0.0.0.0";
      # opencode2: no --cors / "*" wildcard; add explicit origins if a
      # cross-origin web client needs access (server.cors).
      auth.passwordFile = "/run/secrets/opencode/password";
    };
  };

  home = {
    sessionVariables = {
      EDITOR = "hx";
      SSH_AUTH_SOCK = "$HOME/.1password/agent.sock";
      # Make Chromium-family browsers (Edge, Chrome) run natively on Wayland
      # instead of XWayland — fixes flicker on KDE Plasma 6 + NVIDIA.
      NIXOS_OZONE_WL = "1";
      # Provide libstdc++ for pre-built Python wheels (numpy/chromadb via uv)
      LD_LIBRARY_PATH = "${pkgs.stdenv.cc.cc.lib}/lib\${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}";
    };

    sessionPath = [
      "$HOME/.local/bin"
      "$HOME/.cargo/bin"
    ];

    file."external".source = config.lib.file.mkOutOfStoreSymlink "/mnt/data";

    stateVersion = "24.11";

    enableNixpkgsReleaseCheck = false;
  };

  programs.home-manager.enable = true;
}
