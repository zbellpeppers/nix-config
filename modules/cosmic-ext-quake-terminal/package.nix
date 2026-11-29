# cosmic-ext-quake-terminal (https://github.com/M0Rf30/cosmic-ext-quake-terminal)
# — Quake-style dropdown terminal for COSMIC DE, as a user-level daemon.
#
# Runs as a background daemon (started by D-Bus activation on first use) and
# toggles visibility of the user's configured terminal via COSMIC's Wayland
# toplevel management protocol (zcosmic_toplevel_manager_v1) — same role as
# Yakuake/Guake on KDE/GNOME, but built for COSMIC instead.
#
# No autostart: the first `cosmic-ext-quake-terminal toggle` activates the
# daemon. `cosmic-ext-quake-terminal settings` opens the settings window.
#
# How to update:
#   1. Bump `version` and set `hash` to "sha256-AAAA..." (placeholder).
#   2. Build with:
#        nix build --impure --expr 'let f = builtins.getFlake (toString ./.); in f.nixosConfigurations.king.pkgs.callPackage ./modules/cosmic-ext-quake-terminal/package.nix { }'
#      and copy the "got: sha256-..." value back in.
#   3. The pinned COSMIC epoch (libcosmic / cosmic-protocols git revs) must NOT
#      float — upstream breaks the build against libcosmic's pinned rev. The
#      lockfile pins them; only the src hash changes on a 0.x bump. (Per
#      upstream's README, 0.2.0's lockfile also carries the coherent set.)

{
  lib,
  fetchFromGitHub,
  rustPlatform,
  pkg-config,
  wayland,
  libxkbcommon,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "cosmic-ext-quake-terminal";
  version = "0.2.0";

  src = fetchFromGitHub {
    owner = "M0Rf30";
    repo = "cosmic-ext-quake-terminal";
    tag = "0.2.0";
    hash = "sha256-UJ65rhpvu+4KcpFTI8f12OdVwBH+Mrl5SaIALmABmcI=";
  };

  # All git deps (libcosmic workspace, iced, smithay-clipboard, ...) are pinned
  # to exact SHAs in the committed lockfile, so fetching them without hashes
  # stays reproducible by rev. (Computing fixed-output hashes for ~13 git
  # repos would be worse busywork than the pin the lockfile already gives.)
  cargoLock = {
    lockFile = finalAttrs.src + "/Cargo.lock";
    allowBuiltinFetchGit = true;
  };

  # Wayland client library (zcosmic_toplevel_manager_v1 via libcosmic's
  # winit/wayland backend) and the pkg-config that finds it. nixpkgs puts
  # .dev packages in buildInputs (not nativeBuildInputs) — unlike native
  # inputs, buildInputs propagate their .pc paths into pkg-config.
  nativeBuildInputs = [
    pkg-config
  ];
  buildInputs = [
    wayland.dev
    libxkbcommon.dev
  ];

  # Tests touch the real desktop session (Wayland socket, config dir) —
  # they are not flake-buildable here. The binary is still exercised by the
  # install check below (it parses args and prints help).
  doCheck = false;

  doInstallCheck = true;
  installCheckPhase = ''
    "$out/bin/cosmic-ext-quake-terminal" --help
  '';

  meta = {
    description = "Quake-style dropdown terminal for COSMIC DE";
    homepage = "https://github.com/M0Rf30/cosmic-ext-quake-terminal";
    license = lib.licenses.gpl3Only;
    mainProgram = "cosmic-ext-quake-terminal";
    platforms = [ "x86_64-linux" "aarch64-linux" ];
  };
})
