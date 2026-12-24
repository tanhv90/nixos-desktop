{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  ninja,
  pkg-config,
  python3,
  makeWrapper,
  cairo,
  curl,
  libei,
  libnotify,
  libva,
  libxkbcommon,
  openh264,
  openssl,
  pango,
  pipewire,
  systemd,
  tailscale,
  wayland,
  wayland-protocols,
  wayland-scanner,
  wl-clipboard,
  x264,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "tailremote";
  version = "2.4.0";

  src = fetchFromGitHub {
    owner = "LewisOrton";
    repo = "tailremote";
    tag = "v${finalAttrs.version}";
    hash = "sha256-c/jTMfn/e9LEkA/PY+hLlNkHVrm44jfH2gSisNoMhh0=";
  };

  sourceRoot = "${finalAttrs.src.name}/linux";

  postPatch = ''
    # /nix/store is 1775 (root:nixbld, sticky + group-writable) on multi-user NixOS,
    # which upstream's strict (st_mode & 0022) parent-dir check rejects.
    # Also keep `cand` (bin/tailscale) instead of realpath `resolved` (bin/tailscaled),
    # because Tailscale in nixpkgs is a multi-call symlink that dispatches on argv[0].
    substituteInPlace src/tr_tailscale.c \
      --replace-fail '"/usr/bin/tailscale"' '"${tailscale}/bin/tailscale"' \
      --replace-fail \
        '!S_ISDIR(st.st_mode) || st.st_uid != 0 || (st.st_mode & 0022) != 0)' \
        '!S_ISDIR(st.st_mode) || st.st_uid != 0 || (st.st_mode & 0002) != 0 || ((st.st_mode & 0020) != 0 && !((st.st_mode & S_ISVTX) != 0 && strcmp(dir, "/nix/store") == 0)))' \
      --replace-fail \
        'int n = snprintf(out, cap, "%s", resolved);' \
        'int n = snprintf(out, cap, "%s", cand);'
    substituteInPlace src/main.c \
      --replace-fail '"/usr/share/tailremote/web"' '"${placeholder "out"}/share/tailremote/web"'
    # GCC LTO static archives lose symbols under Nix's unwrapped ar/ld.bfd.
    substituteInPlace CMakeLists.txt ../tailrtc/CMakeLists.txt \
      --replace-fail '-flto=auto' ""
  '';

  nativeBuildInputs = [
    cmake
    ninja
    pkg-config
    python3
    wayland-scanner
    makeWrapper
  ];

  buildInputs = [
    libei
    openssl
    pipewire
    systemd
    wayland
    wayland-protocols
  ];

  cmakeFlags = [
    (lib.cmakeFeature "CMAKE_BUILD_TYPE" "Release")
    (lib.cmakeFeature "TAILREMOTE_VERSION" finalAttrs.version)
    (lib.cmakeBool "BUILD_TESTING" false)
  ];

  installPhase = ''
    runHook preInstall
    install -Dm755 tailremote "$out/bin/tailremote"
    install -Dm644 ../packaging/tailremote-host.service \
      "$out/lib/systemd/user/tailremote-host.service"
    install -Dm755 ../packaging/waybar-tailremote.sh \
      "$out/share/tailremote/waybar-tailremote.sh"
    install -Dm644 ../packaging/tailremote.desktop \
      "$out/share/applications/tailremote.desktop"

    install -dm755 "$out/share/tailremote/web"
    cp -a ../../web/. "$out/share/tailremote/web/"
    chmod -R u+w "$out/share/tailremote/web"
    python3 ../../scripts/minify-web.py "$out/share/tailremote/web"

    install -dm755 "$out/share/icons/hicolor/scalable/apps"
    ln -s "$out/share/tailremote/web/icon.svg" \
      "$out/share/icons/hicolor/scalable/apps/tailremote.svg"

    substituteInPlace "$out/share/applications/tailremote.desktop" \
      --replace-fail "/usr/bin/tailremote" "$out/bin/tailremote"
    substituteInPlace "$out/lib/systemd/user/tailremote-host.service" \
      --replace-fail "/usr/bin/tailremote" "$out/bin/tailremote"

    wrapProgram "$out/bin/tailremote" \
      --prefix PATH : ${
        lib.makeBinPath [
          curl
          wl-clipboard
          libnotify
        ]
      } \
      --prefix LD_LIBRARY_PATH : ${
        lib.makeLibraryPath [
          cairo
          curl
          libva
          libxkbcommon
          openh264
          pango
          wayland
          x264
        ]
      }
    runHook postInstall
  '';

  meta = {
    description = "Pure-C11 Wayland remote desktop host over Tailscale & LAN";
    homepage = "https://github.com/LewisOrton/tailremote";
    license = lib.licenses.agpl3Only;
    mainProgram = "tailremote";
    platforms = lib.platforms.linux;
  };
})
