# dropshade (https://github.com/samuelba/dropshade) — drop-down terminal for
# COSMIC (wlr-layer-shell); opening it once from the launcher registers F12.
# See `modules/README.md` for update steps and RUNPATH/Cargo.lock pitfalls.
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

  # checked-in copy; tarball doesn't reference it (store paths at eval = fragile)
  cargoLock = {
    lockFile = ./Cargo.lock;
  };

  # .dev variants provide the .pc files pkg-config needs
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

  # dlopen'd deps need explicit RUNPATH or startup fails; --print-rpath/--set-rpath
  # works with any patchelf (build env's predates --add-runpath)
  postFixup = ''
    bin="$out/bin/dropshade"
    oldRpath="$(patchelf --print-rpath "$bin" || true)"
    if [ -n "$oldRpath" ]; then
      patchelf --set-rpath "${wayland}/lib:${vulkan-loader}/lib:$oldRpath" "$bin"
    else
      patchelf --set-rpath "${wayland}/lib:${vulkan-loader}/lib" "$bin"
    fi
  '';

  # launcher entry + icons (opening once registers F12)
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
    # workspace MIT; bundled GNOME ext is GPL-2.0+ (not installed)
    license = lib.licenses.mit;
    mainProgram = "dropshade";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
  };
})
