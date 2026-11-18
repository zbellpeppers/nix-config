# drm-colortemp (https://github.com/jjo/drm-colortemp) — DRM color temperature
# control for COSMIC DE.
#
# A workaround for COSMIC not implementing wlr-gamma-control-unstable-v1: a
# daemon watches for VT switches (when the compositor briefly releases DRM
# master) and re-applies the gamma LUT, so night/day temperatures stick.
#
# The crate is named drm-colortemp-rs; upstream packaging renames the binary
# to drm-colortemp, which we mirror in installPhase.
#
# How to update to a new release:
#   1. Bump `version` below and set `hash` to "" (keep the "sha256-" prefix).
#   2. Build with:
#        nix build --impure --expr 'let f = builtins.getFlake (toString ./.); in f.nixosConfigurations.king.pkgs.callPackage ./modules/drm-colortemp/drm-colortemp.nix { }'
#      and copy the "got: sha256-..." value back in.
#   3. Dependencies are pinned via cargoLock (in-tree Cargo.lock), so only
#      the src hash changes on an update.

{
  lib,
  fetchFromGitHub,
  rustPlatform,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "drm-colortemp";
  version = "2.1.0";

  src = fetchFromGitHub {
    owner = "jjo";
    repo = "drm-colortemp";
    tag = "v${finalAttrs.version}";
    hash = "sha256-rljZfkRjWObswtH+OK9O1pOGOYtCN8tS/qu4nljTBxs=";
  };

  cargoLock = { lockFile = finalAttrs.src + "/Cargo.lock"; };

  # Upstream `check()` runs `cargo test --frozen --release`; the unit tests
  # touch the `nix` user/process APIs, so keep them off the sandbox by
  # default. The install check below still exercises the binary.
  doCheck = false;

  installPhase = ''
    runHook preInstall

    # Single Rust binary; renamed to match upstream's distro packaging.
    # The target dir has the host triple subdir (cargoBuildHook passes --target).
    mkdir -p $out/bin
    install -m 755 target/*/release/drm-colortemp-rs $out/bin/drm-colortemp

    # Reference config (matches DEFAULT_DAEMON_CONFIG in src/main.rs). The
    # NixOS module renders its own /etc/default/drm-colortemp.conf from
    # options, so this copy is only for `man`-style reference.
    install -Dm 644 drm-colortemp.conf \
      $out/share/doc/drm-colortemp/default.conf

    install -Dm 644 README.md $out/share/doc/drm-colortemp/README.md
    install -Dm 644 LICENSE $out/share/licenses/drm-colortemp/LICENSE

    runHook postInstall
  '';

  # The binary needs root to write CRTC gamma LUTs; this only checks it
  # parses and prints usage/help without a DRM device.
  doInstallCheck = true;
  installCheckPhase = ''
    "$out/bin/drm-colortemp" --help
  '';

  meta = {
    description = "DRM color temperature control for COSMIC DE (wlr-gamma-control workaround)";
    homepage = "https://github.com/jjo/drm-colortemp";
    changelog = "https://github.com/jjo/drm-colortemp/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.asl20;
    mainProgram = "drm-colortemp";
    platforms = [ "x86_64-linux" "aarch64-linux" ];
  };
})
