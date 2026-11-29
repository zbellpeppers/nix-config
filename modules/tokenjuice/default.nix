# tokenjuice — token-aware output reduction for shell commands
# (https://github.com/vincentkoc/tokenjuice, npm: tokenjuice).
#
# The published npm tarball ships a prebuilt dist/ — no build step and no
# runtime dependencies (every dep in package.json is a devDependency).
# A plain wrapper over `dist/cli/main.js` is honest and avoids vendored
# npm lock machinery for an empty dep tree; the CLI runs under nodejs.
#
# How to update:
#   1. Bump `version`.
#   2. Fetch the tarball and fill in the sha256:
#        curl -sL https://registry.npmjs.org/tokenjuice/-/tokenjuice-<ver>.tgz | sha256sum
#      then convert hex → base64:
#        nix hash to-sri --type sha256 <hex>
#   3. Watch for: bin path changes (package.json → bin), and dist/ layout
#      changes (this wrapper points at dist/cli/main.js).

{
  lib,
  fetchurl,
  nodejs,
  runCommand,
}:

let
  pname = "tokenjuice";
  version = "0.10.0";

  src = fetchurl {
    url = "https://registry.npmjs.org/tokenjuice/-/tokenjuice-${version}.tgz";
    sha256 = "sha256-O0rUo4//mpo/gzwh19cL0fWq6xfjuQkwaT8tvtd9zyE=";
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

runCommand "tokenjuice-${version}" {
  nativeBuildInputs = [ nodejs ];
  meta = meta;
} ''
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
