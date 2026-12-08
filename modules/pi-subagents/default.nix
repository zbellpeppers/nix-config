# pi-subagents — Pi extension for single-agent delegation and scripted
# multi-agent workflows (npm: pi-subagents). Self-maintained so the king
# delivery fix (defer subagent completion wakes while the parent is mid-run —
# see defer-wake-while-busy.mjs) applies at every build and survives
# reinstalls. Pattern: skill `modules-registry`.
#
# Update: bump version → src hash → npmDepsHash "" → build (fill got values).
# Watch: the patch script locates createParentWake by content in the rollup
# bundle; if upstream reshapes it, the build fails loudly — rebase
# defer-wake-while-busy.mjs against the new bundle, do not relax assertions.

{
  lib,
  buildNpmPackage,
  fetchurl,
  nodejs,
  nix-update-script,
}:
buildNpmPackage (finalAttrs: {
  pname = "pi-subagents";
  version = "0.90.0";

  src = fetchurl {
    url = "https://registry.npmjs.org/pi-subagents/-/pi-subagents-${finalAttrs.version}.tgz";
    hash = "sha256-mf/FM8IR7ZQlsLaUHnUAYVyudxCeaFUbjegz3jmjRgo=";
  };

  npmDepsHash = "sha256-hgmpSJ/cl9oazB2nvjP/o6BItWarkCQy6yOlgBcoQOk=";

  # ships prebuilt (bundle/); the pi manifest points extensions at
  # bundle/index.js — there is no build step to run
  dontNpmBuild = true;

  # npm tarballs ship without a lockfile; npmDeps requires one. Generated
  # from the peer-stripped package.json (deps are exact-pinned upstream).
  # @earendil-works/* and typebox peers are provided by the pi host (jiti
  # VIRTUAL_MODULES aliases them at load); npm would auto-install registry
  # copies and pin npmDepsHash to whatever pi version is latest at build
  # time. Then apply the king delivery fix to the prebuilt bundle.
  postPatch = ''
    cp ${./package-lock.json} package-lock.json
    ${nodejs}/bin/node -e '
      const fs = require("node:fs");
      const pkg = JSON.parse(fs.readFileSync("package.json", "utf8"));
      delete pkg.peerDependencies;
      fs.writeFileSync("package.json", JSON.stringify(pkg, null, 2) + "\n");
    '
    ${nodejs}/bin/node ${./defer-wake-while-busy.mjs} bundle
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Pi extension for single-agent delegation and scripted multi-agent workflows";
    homepage = "https://github.com/nicobailon/pi-subagents";
    changelog = "https://github.com/nicobailon/pi-subagents/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
  };
})