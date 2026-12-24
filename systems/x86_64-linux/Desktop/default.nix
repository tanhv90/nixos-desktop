# Desktop - Stationary PC (i7-13700F, RTX 3060, 32GB DDR4)
{
  inputs,
  pkgs,
  config,
  ...
}:
{
  imports = [
    inputs.disko.nixosModules.disko
    inputs.sops-nix.nixosModules.sops
    inputs.fcitx5-lotus.nixosModules.fcitx5-lotus
    inputs.mandara.nixosModules.default
    inputs.luciole.nixosModules.default
    ./hardware.nix
    ./disk.nix
  ];

  # Enable modules
  kbb = {
    fish.enable = true; # system-level, required for fish as login shell
    docker.enable = true;
    fcitx5 = {
      enable = true;
      users = [ "kbb" ];
    };
    tailscale = {
      enable = true;
      authKeyFile = config.sops.secrets."tailscale/auth_key".path;
      exitNode = true;
      ssh = true;
    };
    cloudflared = {
      enable = true;
      tokenFile = config.sops.secrets."cloudflared/tunnel_token".path;
    };
    appimage.enable = true;
    cups.enable = true;
    ssh.enable = true;
    rustdesk.enable = true; # root --service, required for remote input on Wayland
    sunshine.enable = true;
    steam.enable = true;
    fonts.enable = true;
  };

  # Timezone
  time.timeZone = "Asia/Ho_Chi_Minh";

  # Bootloader
  boot.loader = {
    systemd-boot.enable = true;
    efi.canTouchEfiVariables = true;
    efi.efiSysMountPoint = "/boot";
  };

  # Kernel: newest stable mainline instead of nixpkgs' default LTS (6.18).
  # linuxPackages_latest tracks the latest upstream stable release; use
  # linuxPackages_testing for mainline RCs. The NVIDIA modules are rebuilt
  # against whatever kernel is selected here, so they follow automatically.
  boot.kernelPackages = pkgs.linuxPackages_latest;

  # Networking
  networking = {
    hostName = "Desktop";
    networkmanager.enable = true;
    firewall.allowedTCPPorts = [ 47623 ];
  };

  # Umbriel (wlroots compositor) is the only desktop session on this machine.
  # COSMIC is not installed; Luciole is the file manager.
  programs.umbriel.enable = true;
  services.displayManager.defaultSession = "umbriel";

  # Login screen: Mandara Login (GPUI, greetd + cage) instead of a TUI.
  # The module wires greetd itself, registers the `mandara-lock` PAM service,
  # and defaults the fonts/services/portal pieces to what Mandara's Studio
  # expects.
  # The package is pinned to the flake's cached build: the module default
  # would compile the shell with our nixpkgs.
  programs.mandara = {
    enable = true;
    package = inputs.mandara.packages.${pkgs.stdenv.hostPlatform.system}.mandara;
    greeter.enable = true;
  };

  # Luciole (Noctalia's Wayland file manager) replaces COSMIC Files.
  # The module only installs the package; GVfs below provides Trash and
  # remote mounts.
  programs.luciole.enable = true;

  # Desktop services and defaults that the COSMIC module used to supply.
  # Mandara's NixOS module already enables polkit, accounts-daemon, geoclue2,
  # udisks2, upower, power-profiles-daemon and gnome-keyring.
  services.gvfs.enable = true;
  services.libinput.enable = true;
  services.system76-scheduler.enable = true;
  services.switcherooControl.enable = true;
  security.polkit.enablePkexecWrapper = true;
  xdg.sounds.enable = true;
  xdg.icons.fallbackCursorThemes = [ "Adwaita" ];
  qt = {
    enable = true;
    platformTheme = "qt5ct";
  };

  # Portals: programs.umbriel configures xdg.portal with
  # xdg-desktop-portal-umbriel (plus GTK for file chooser/Secret) and Mandara
  # supplies the GTK fallback. There is no COSMIC portal anymore.

  # Audio (PipeWire)
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    jack.enable = true;
  };

  # NVIDIA proprietary drivers
  services.xserver.videoDrivers = [ "nvidia" ];

  hardware = {
    bluetooth.enable = true;

    graphics = {
      enable = true;
      enable32Bit = true;
    };

    nvidia = {
      modesetting.enable = true;
      open = false;
      nvidiaSettings = true;
      # No `package` pin — uses nixpkgs default (newest production driver),
      # same as the /mnt/data/nixos-config checkout. Verify with
      # `nvidia-smi` and `docker run --gpus all <image> nvidia-smi` after rebuild.
    };
  };

  # NTFS data partition (second NVMe)
  fileSystems."/mnt/data" = {
    device = "/dev/disk/by-uuid/4F39D88A0D52E8C5";
    fsType = "ntfs3";
    options = [
      "defaults"
      "nofail"
      "uid=1000"
      "gid=100"
    ];
  };

  # SOPS secrets
  sops = {
    defaultSopsFile = ../../../secrets/secrets.yaml;
    age.keyFile = "/var/lib/sops/age/keys.txt";
    secrets."user/kbb_hashed_password".neededForUsers = true;
    secrets."cloudflared/tunnel_token" = { };
    secrets."tailscale/auth_key" = { };
    secrets."opencode/password" = {
      owner = "kbb";
    };
    # Dedicated GitHub SSH key for AI agents / headless git (not 1Password)
    secrets."github/ssh_private_key" = {
      owner = "kbb";
    };
  };

  # User account
  users.mutableUsers = false;
  users.users.kbb = {
    isNormalUser = true;
    hashedPasswordFile = "/run/secrets-for-users/user/kbb_hashed_password";
    extraGroups = [ "wheel" "networkmanager" "docker" "uinput" "input" ];
    shell = pkgs.fish;
    linger = true;
  };

  programs.zsh.enable = true;

  # Pin GitHub's host key so headless agents never hit an interactive prompt
  programs.ssh.knownHosts."github.com" = {
    hostNames = [ "github.com" ];
    publicKey = "github.com ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";
  };

  # Nix LD — provide standard FHS lib paths for pre-built binaries (uv, etc.).
  # The GTK/Electron set below lets apps installed outside Nix — notably
  # Factory Desktop, installed by its own .sh installer into
  # ~/.local/share/factory-desktop — find their runtime libraries.
  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = with pkgs; [
    stdenv.cc.cc.lib

    # Electron (Chromium) runtime
    alsa-lib
    at-spi2-atk
    at-spi2-core
    atk
    cairo
    cups
    dbus
    expat
    fontconfig
    freetype
    gdk-pixbuf
    glib
    gtk3
    harfbuzz
    libdrm
    libgbm
    libGL
    libnotify
    libpulseaudio
    libsecret
    libxkbcommon
    nspr
    nss
    pango
    libx11
    libxcomposite
    libxcursor
    libxdamage
    libxext
    libxfixes
    libxi
    libxrandr
    libxrender
    libxscrnsaver
    libxtst
    libxcb
    libxshmfence
  ];

  # Nix settings
  nix = {
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 7d";
    };
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      trusted-users = [ "root" "kbb" ];
      auto-optimise-store = true;
      extra-substituters = [
        "https://cache.numtide.com"
        "https://mandara.cachix.org"
        "https://noctalia.cachix.org"
      ];
      extra-trusted-public-keys = [
        "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
        "mandara.cachix.org-1:oOp26vScHzVwCDKAGScpvgPFE8r06UQpDyCdA5u1gh8="
        "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
      ];
    };
  };

  # System packages (essentials only — apps go in home-manager)
  environment.systemPackages = with pkgs; [
    git
    vim
    sops
    ffmpeg
    firefox
    ntfs3g
    pciutils
    usbutils
    lm_sensors
    smartmontools
    wl-clipboard-rs

    # Kept from the COSMIC module now that the desktop itself is gone.
    adwaita-icon-theme
    hicolor-icon-theme
    playerctl
    pulseaudio # provides pactl for PipeWire
    xdg-user-dirs
  ];

  system.stateVersion = "24.11";
}
