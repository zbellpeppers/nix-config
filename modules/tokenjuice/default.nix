# tokenjuice — deterministic output compaction CLI (npm: tokenjuice);
# self-maintained ahead of nixpkgs. The published tarball ships a fully
# esbuild-bundled dist/ with ZERO runtime deps (only Node >= 22), so this is
# a plain unpack+wrap, not buildNpmPackage.
# Update: bump version + src hash, then regenerate the vendored pi extension
# (home-manager/king/pi/tokenjuice/tokenjuice.js):
#   PI_CODING_AGENT_DIR=$(mktemp -d) nix run .#tokenjuice -- install pi  (or
#   run the built binary directly), diff the generated file, replace the
#   vendored copy, re-verify pi loads it (pi -e ... --list-models).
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
