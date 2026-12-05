# dropshade (https://github.com/samuelba/dropshade) — drop-down terminal for
# COSMIC (wlr-layer-shell); opening it once from the launcher registers F12.
# See skill `dropshade` for update steps and RUNPATH/Cargo.lock pitfalls.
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
  version = "0.14.6";

  src = fetchFromGitHub {
    owner = "samuelba";
    repo = "dropshade";
    tag = "v${finalAttrs.version}";
    hash = "sha256-sOGsa70URNQE27ths35s7Q1mSRwIEAqTCGXzppIgINQ=";
  };

  # Checked in (copied from the tag); all deps are crates.io. Not referenced
  # from the source tarball — reading store paths at eval time is fragile.
  cargoLock = {
    lockFile = ./Cargo.lock;
  };

  # wayland (client), xkbcommon, fontconfig+freetype (alacritty_terminal),
  # vulkan-loader (wgpu); the .dev variants provide the .pc files pkg-config
  # needs.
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

  # dlopen'd at runtime, never linked (wayland-client, vulkan): explicit
  # RUNPATH entries are required or the app fails at startup.
  # --print-rpath/--set-rpath: works with any patchelf (build env's predates --add-runpath).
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
  # (opening it once is what registers the F12 shortcut).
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
