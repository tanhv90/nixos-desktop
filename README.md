# kbb's Desktop

NixOS flake for one desktop. Umbriel is the compositor, Mandara is the shell,
and the COSMIC desktop is not installed. Luciole is the file manager.

## Hardware

| Component | Detail |
|-----------|--------|
| CPU | Intel i7-13700F |
| GPU | NVIDIA RTX 3060 (proprietary driver) |
| RAM | 32GB DDR4 |
| Disk | NVMe 0: ESP + swap + btrfs (`@`, `@home`); NVMe 1: NTFS at `/mnt/data` |

## Desktop

| Piece | What it does |
|-------|--------------|
| Umbriel | Wayland compositor and session |
| Mandara | Bar, dock, launcher, notifications, OSDs, lock screen |
| Mandara Login | Login screen on greetd + cage |
| `Mod+Return` | Open WezTerm |
| `Mod` | Open Mandara launcher |
| `Mod+E` | Open Luciole |

## Apps

| App | Purpose |
|-----|---------|
| Luciole | File manager |
| Loupe | Image viewer, default for image files |
| PhotoCraft | Image editor with layers, masks, PSD/PSB support |
| PdfCraft | PDF viewer and workbench, default for PDFs |
| GNOME Text Editor | Simple text editor, default for text and Markdown |
| VS Code | Code editor for projects |
| WezTerm | Terminal |
| Helix | Terminal text editor (`EDITOR=hx`) |
| Yazi | Terminal file manager |
| Firefox, Zen, Edge, Chrome, Vivaldi | Web browsers |
| ONLYOFFICE | Word, spreadsheet, and presentation files |
| Calibre | E-book library and reader |
| mpv | Video and audio player |
| OBS Studio | Screen recording and streaming |
| Telegram, Discord | Messaging |
| RustDesk | Remote desktop |
| Proton VPN | VPN client |
| 1Password | Password manager |
| Droid, Claude Code/Desktop, OpenCode, Orca, Grok | AI development tools |
| Infinitary | AI studio with a first mate and crew |

## Structure

```
flake.nix
├── systems/     NixOS hosts
├── homes/       Home Manager users
├── modules/
│   ├── nixos/   system modules, auto-loaded
│   └── home/    user modules, auto-loaded
└── secrets/     SOPS-encrypted secrets
```

Each module exposes `kbb.<name>.enable = true`.

## Usage

```bash
sudo nixos-rebuild switch --flake .#Desktop
nix flake update
```

## Docs

- [Fresh install](docs/install.md)
- [SOPS secrets](docs/sops.md)
- [Chroot rebuild](docs/chroot-rebuild.md)
- [GUI automation and computer-use](docs/computer-use.md)
