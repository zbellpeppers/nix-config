# drm-colortemp derivation; crate is drm-colortemp-rs, renamed at install. See skill `drm-colortemp`.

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

  # tests touch nix user/process APIs — sandbox can't; installCheck exercises the binary
  doCheck = false;

  installPhase = ''
    runHook preInstall

    # rename to match upstream packaging; target/ has a host-triple subdir
    mkdir -p $out/bin
    install -m 755 target/*/release/drm-colortemp-rs $out/bin/drm-colortemp

    # reference config only — the NixOS module renders /etc/default/drm-colortemp.conf
    install -Dm 644 drm-colortemp.conf \
      $out/share/doc/drm-colortemp/default.conf

    install -Dm 644 README.md $out/share/doc/drm-colortemp/README.md
    install -Dm 644 LICENSE $out/share/licenses/drm-colortemp/LICENSE

    runHook postInstall
  '';

  # needs root for CRTC gamma LUTs; --help proves parsing without a DRM device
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
