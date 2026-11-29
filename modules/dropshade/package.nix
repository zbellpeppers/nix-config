# dropshade (https://github.com/samuelba/dropshade)
# — Drop-down terminal for COSMIC DE (and other layer-shell compositors).
#
# Native Wayland app (iced + alacritty_terminal) that uses wlr-layer-shell to
# slide a terminal down over your windows. On COSMIC, opening it once from the
# app launcher registers F12 in COSMIC's custom keyboard shortcuts; any custom
# shortcut can also just run `dropshade toggle`.
#
# Replaces cosmic-ext-quake-terminal, whose released version (0.2.0) only
# minimizes/activates a normally-sized terminal — upstream removed its
# geometry settings as non-functional.
#
# How to update:
#   1. Bump `version` and set `hash` to "sha256-AAAA..." (placeholder).
#   2. Build with:
#        nix build --impure --expr 'let f = builtins.getFlake (toString ./.); in f.nixosConfigurations.king.pkgs.callPackage ./modules/dropshade/package.nix { }'
#      and copy the "got: sha256-..." value back in.
#   3. All deps are crates.io (no git deps in Cargo.lock), so the lockfile
#      pins everything.

{
  lib,
  fetchFromGitHub,
  rustPlatform,
  pkg-config,
  wayland,
  libxkbcommon,
  fontconfig,
  freetype,
  vulkan-loader,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "dropshade";
  version = "0.14.4";

  src = fetchFromGitHub {
    owner = "samuelba";
    repo = "dropshade";
    tag = "v${finalAttrs.version}";
    hash = "sha256-bURY+y8hCkfBZajXZO/c+evB7VU0rRWqkesWqsoZOsE=";
  };

  # Lockfile is checked in next to this file (copied from the v0.14.4 tag):
  # all deps are crates.io, so no hashes are needed. (Not referenced from the
  # source tarball: reading it out of the store path at eval time is fragile.)
  cargoLock = {
    lockFile = ./Cargo.lock;
  };

  # Linked libs: wayland (wayland-client/wayland-backend client_system),
  # xkbcommon (keysyms), fontconfig + freetype (alacritty_terminal font
  # rasterisation), vulkan-loader (wgpu). The .dev variants provide the
  # .pc files pkg-config needs.
  nativeBuildInputs = [
    pkg-config
  ];
  buildInputs = [
    wayland
    wayland.dev
    libxkbcommon
    libxkbcommon.dev
    fontconfig
    freetype
    vulkan-loader
  ];

  # dlopen'd at runtime, never linked (so no DT_NEEDED, and rustc never
  # records their dirs in RUNPATH):
  #   - libwayland-client.so.0 — wayland-client/wayland-sys (dlopen feature)
  #   - libvulkan.so.1 — wgpu (vulkan backend)
  # Without explicit RUNPATH entries the app fails at startup (NoWaylandLib /
  # no Vulkan ICD), notably when started without a session LD_LIBRARY_PATH.
  # --print-rpath/--set-rpath: works with any patchelf version (the build
  # env's is older than --add-runpath).
  postFixup = ''
    bin="$out/bin/dropshade"
    oldRpath="$(patchelf --print-rpath "$bin" || true)"
    if [ -n "$oldRpath" ]; then
      patchelf --set-rpath "${wayland}/lib:${vulkan-loader}/lib:$oldRpath" "$bin"
    else
      patchelf --set-rpath "${wayland}/lib:${vulkan-loader}/lib" "$bin"
    fi
  '';

  # Install the launcher entry + icons so COSMIC's app launcher shows it
  # (opening it once is what registers the F12 shortcut). GNOME-extension
  # assets are irrelevant on COSMIC and are not installed.
  postInstall = ''
    install -Dm644 packaging/dev.samuelba.Dropshade.desktop $out/share/applications/dev.samuelba.Dropshade.desktop
    install -Dm644 packaging/dev.samuelba.Dropshade.metainfo.xml $out/share/metainfo/dev.samuelba.Dropshade.metainfo.xml
    install -Dm644 packaging/icons/hicolor/scalable/apps/dev.samuelba.Dropshade.svg $out/share/icons/hicolor/scalable/apps/dev.samuelba.Dropshade.svg
    install -Dm644 packaging/icons/hicolor/scalable/apps/dev.samuelba.Dropshade-tray.svg $out/share/icons/hicolor/scalable/apps/dev.samuelba.Dropshade-tray.svg
    install -Dm644 packaging/icons/hicolor/symbolic/apps/dev.samuelba.Dropshade-symbolic.svg $out/share/icons/hicolor/symbolic/apps/dev.samuelba.Dropshade-symbolic.svg
  '';

  # Tests are not runnable in the sandbox.
  doCheck = false;

  doInstallCheck = true;
  installCheckPhase = ''
    "$out/bin/dropshade" --version
  '';

  meta = {
    description = "Drop-down terminal for Wayland compositors (layer shell)";
    homepage = "https://github.com/samuelba/dropshade";
    # Workspace is MIT; the bundled GNOME extension is GPL-2.0+ (not
    # installed by this package).
    license = lib.licenses.mit;
    mainProgram = "dropshade";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
  };
})
