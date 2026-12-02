# Package derivation for drm-colortemp (https://github.com/jjo/drm-colortemp).
# The crate is named drm-colortemp-rs; installPhase renames the binary to
# match upstream distro packaging. See skill `drm-colortemp` for update steps.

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

  # Unit tests touch the `nix` user/process APIs — keep out of the sandbox;
  # the install check below still exercises the binary.
  doCheck = false;

  installPhase = ''
    runHook preInstall

    # Renamed to match upstream distro packaging; the target dir has the
    # host-triple subdir (cargoBuildHook passes --target).
    mkdir -p $out/bin
    install -m 755 target/*/release/drm-colortemp-rs $out/bin/drm-colortemp

    # Reference config only (matches DEFAULT_DAEMON_CONFIG in src/main.rs);
    # the NixOS module renders its own /etc/default/drm-colortemp.conf.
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
