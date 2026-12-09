# pi-web — web UI for the pi coding agent (npm: @agegr/pi-web); built from the
# npm tarball, which ships prebuilt .next/ (npm build skipped).
# Update: bump version → tarball sha256 → regenerate package-lock.json
# (npm install --package-lock-only --ignore-scripts) → npmDepsHash="" + build
# via callPackage against the flake's nixpkgs (pattern: skill modules-registry)
# → copy the got: sha256 back in.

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

  # tarball ships prebuilt .next/; next build would need devDeps for no gain
  dontNpmBuild = true;

  # tarball ships no lockfile — vendor one generated against this package.json.
  # It also lacks scripts/ but package.json carries lifecycle scripts npm would
  # run; nothing needs them (postinstall = macOS chmod workaround) — drop.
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

  # Tarball bakes build-time preview secrets into prerender-manifest.json;
  # previewModeId gates the proxy's revalidate header. Store install is
  # immutable (CLI can't re-rotate at launch) — rotate at build time so the
  # published values can't bypass the proxy. CLI's read-only warning: harmless.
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
