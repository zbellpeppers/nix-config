# pi-web — web UI for the Pi coding agent
# (https://github.com/agegr/pi-web, npm: @agegr/pi-web).
#
# Built from the published npm tarball, which already ships the prebuilt
# .next/ (Next.js app) — so the npm build step is skipped and only runtime
# dependencies are fetched.
#
# How to update:
#   1. Bump `version`.
#   2. Fetch the tarball and fill in the sha256:
#        curl -sL https://registry.npmjs.org/@agegr/pi-web/-/pi-web-<ver>.tgz | sha256sum
#   3. Regenerate the vendored lock for the new version:
#        cd /tmp && rm -rf piweb && mkdir piweb && cd piweb
#        curl -sL https://registry.npmjs.org/@agegr/pi-web/-/pi-web-<ver>.tgz | tar xz
#        cd package && npm install --package-lock-only --ignore-scripts
#        cp package-lock.json ~/nix-config/modules/pi-web/package-lock.json
#   4. Set npmDepsHash = "" and build (this flake has no `packages` output;
#      build via the flake's own nixpkgs):
#        nix build --impure --no-link --expr '
#          let flake = builtins.getFlake (toString ./.);
#              pkgs = flake.inputs.nixpkgs.legacyPackages.x86_64-linux;
#          in pkgs.callPackage ./modules/pi-web/pi-web.nix { }'
#      then copy the "got: sha256-..." value from the failure back in.
#   5. Watch for: bin/ launcher changes, dependency churn (npmDepsHash),
#      and the .next build dir (must stay in the tarball).

{
  lib,
  buildNpmPackage,
  fetchurl,
  nodejs,
  python3,
  pkg-config,
}:

buildNpmPackage (finalAttrs: {
  pname = "pi-web";
  version = "0.21.0";

  src = fetchurl {
    url = "https://registry.npmjs.org/@agegr/pi-web/-/pi-web-${finalAttrs.version}.tgz";
    sha256 = "sha256-QmKhrQitSvgmhIGCHRUjWf0Rr3LDtKak9cy29TGZak4=";
  };

  # The tarball ships prebuilt .next/; running `next build` would need the
  # devDependencies (tsc, vite, plugin builders) for no gain.
  dontNpmBuild = true;

  # The npm tarball ships no lock file; vendor one generated against this
  # exact package.json (npm install --package-lock-only). Regenerate on
  # dependency churn.
  #
  # The tarball also doesn't ship the scripts/ directory — but its package.json
  # still carries lifecycle/build scripts that npm would execute during the
  # fixed-output prefetch or the install hook. Nothing in the prebuilt tarball
  # needs them (postinstall is a macOS-only chmod workaround), so drop them.
  postPatch = ''
    cp ${./package-lock.json} package-lock.json

    ${lib.getExe' nodejs "node"} --eval '
      const pkg = require("./package.json");
      delete pkg.scripts;
      require("fs").writeFileSync("package.json", JSON.stringify(pkg, null, 2));
    '
  '';

  # node-pty is a dependency with a native build (node-gyp).
  nativeBuildInputs = [
    python3
    pkg-config
  ];

  # Fresh preview-mode secrets baked into the installed .next/. The npm
  # tarball ships .next/prerender-manifest.json with build-time preview
  # secrets baked in — `previewModeId` is what Next compares against the
  # x-prerender-revalidate header to skip the proxy's auth/Host/Origin
  # checks. The CLI re-rotates them at launch, but only in a writable
  # install (a /nix/store install is immutable, so it can't) — so rotate
  # them here, at package-build time, so the published values can't be
  # used to bypass the proxy. The CLI will warn about the read-only dir
  # at launch; that warning is harmless (the manifest is freshly baked).
  postInstall = ''
    export PI_WEB_OUT="$out"
    ${lib.getExe' nodejs "node"} --eval '
      const fs = require("fs");
      const path = require("path");
      const crypto = require("crypto");
      const manifestPath = path.join(process.env.PI_WEB_OUT, "lib/node_modules/@agegr/pi-web/.next/prerender-manifest.json");
      const manifest = JSON.parse(fs.readFileSync(manifestPath, "utf8"));
      manifest.preview = {
        ...manifest.preview,
        previewModeId: crypto.randomBytes(16).toString("hex"),
        previewModeSigningKey: crypto.randomBytes(32).toString("hex"),
        previewModeEncryptionKey: crypto.randomBytes(32).toString("hex"),
      };
      fs.writeFileSync(manifestPath, JSON.stringify(manifest));
    '
  '';

  npmDepsHash = "sha256-EEknjRhkt/oAbXnN0kEROp0LHlDYoMfHmbdjqNVNpXw=";

  meta = {
    description = "Web UI for the pi coding agent";
    homepage = "https://github.com/agegr/pi-web";
    downloadPage = "https://www.npmjs.com/package/@agegr/pi-web";
    license = lib.licenses.mit;
    platforms = nodejs.meta.platforms;
    mainProgram = "pi-web";
  };
})
