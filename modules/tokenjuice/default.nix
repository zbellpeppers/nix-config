# tokenjuice (https://github.com/vincentkoc/tokenjuice, npm) — token-aware
# output reduction. The npm tarball ships a prebuilt dist/ with no runtime
# deps (every dep in package.json is a devDependency), so a plain wrapper over
# dist/cli/main.js avoids vendored npm lock machinery.
# Update: bump `version`, then run modules/tokenjuice/update-hashes.xsh.
# Watch for: bin path (package.json → bin) and dist/ layout changes.

{
  lib,
  fetchurl,
  nodejs,
  runCommand,
}:

let
  pname = "tokenjuice";
  version = "0.11.3";

  src = fetchurl {
    url = "https://registry.npmjs.org/tokenjuice/-/tokenjuice-${version}.tgz";
    sha256 = "sha256-DFfPyhRfZ8kG7d8+EmovrCUHMFTzPlEAXSKfmaL4T7Q=";
  };

  meta = {
    description = "Token-aware output reduction for shell commands (tokenjuice CLI)";
    homepage = "https://github.com/vincentkoc/tokenjuice";
    downloadPage = "https://www.npmjs.com/package/tokenjuice";
    license = lib.licenses.mit;
    platforms = nodejs.meta.platforms;
    mainProgram = pname;
  };
in

runCommand "tokenjuice-${version}"
  {
    nativeBuildInputs = [ nodejs ];
    meta = meta;
  }
  ''
    mkdir -p $out/bin

    tar -xzf ${src} -C .

    # The tarball ships the prebuilt dist/ — install the full package root
    # (the CLI imports package.json via relative path), then wire the bin file.
    cp -r package/* $out/
    chmod +x $out/dist/cli/main.js

    printf '#!/bin/sh\nexec %s/bin/node %s/dist/cli/main.js "$@"\n' \
      "${nodejs}" "$out" > $out/bin/${pname}
    chmod +x $out/bin/${pname}
  ''
