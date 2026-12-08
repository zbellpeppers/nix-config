# tokenjuice — deterministic output compaction CLI (npm: tokenjuice);
# self-maintained ahead of nixpkgs. The published tarball ships a fully
# esbuild-bundled dist/ with ZERO runtime deps (only Node >= 22), so this is
# a plain unpack+wrap, not buildNpmPackage.
# Update: bump version + src hash, then build via callPackage against the
# flake's nixpkgs (pattern: skill modules-registry) → copy got: values back.
# (2026-12-08: shelved — rtk-rewrite won the one-slot token-cost decision
# for hermes. The vendored pi extension went to
# archive/pi/home-manager/king/pi/tokenjuice/ with pi. Revival: git mv back
# to modules/tokenjuice + modules/default.nix registry + ai/default.nix
# systemPackages.)
{
  lib,
  stdenvNoCC,
  fetchurl,
  nodejs_26,
  makeBinaryWrapper,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "tokenjuice";
  version = "0.11.3";

  src = fetchurl {
    url = "https://registry.npmjs.org/tokenjuice/-/tokenjuice-${finalAttrs.version}.tgz";
    hash = "sha256-DFfPyhRfZ8kG7d8+EmovrCUHMFTzPlEAXSKfmaL4T7Q=";
  };

  sourceRoot = "package";

  nativeBuildInputs = [ makeBinaryWrapper ];

  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib/tokenjuice $out/bin
    cp -r dist package.json README.md $out/lib/tokenjuice/
    makeBinaryWrapper ${lib.getExe nodejs_26} $out/bin/tokenjuice \
      --add-flags "$out/lib/tokenjuice/dist/cli/main.js"
    runHook postInstall
  '';

  installCheckPhase = ''
    runHook preInstallCheck
    $out/bin/tokenjuice --version
    runHook postInstallCheck
  '';

  meta = {
    description = "Deterministic output compaction for terminal-heavy agent workflows";
    homepage = "https://github.com/vincentkoc/tokenjuice";
    changelog = "https://github.com/vincentkoc/tokenjuice/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.mit;
    mainProgram = "tokenjuice";
    platforms = lib.platforms.all;
  };
})
