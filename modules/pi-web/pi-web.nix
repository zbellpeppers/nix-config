# pi-web — web UI for the pi coding agent (npm: @agegr/pi-web); built from the
# npm tarball, which ships prebuilt .next/ (npm build skipped).
# Update: bump version → tarball sha256 → regenerate package-lock.json
# (npm install --package-lock-only --ignore-scripts) → npmDepsHash="" + build
# via callPackage against the flake's nixpkgs (pattern: `modules/README.md`)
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
  version = "0.27.0";

  src = fetchurl {
    url = "https://registry.npmjs.org/@agegr/pi-web/-/pi-web-${finalAttrs.version}.tgz";
    sha256 = "sha256-1eBz/0zUFwvGf88PmRJ2+WpDnhcgAzH6ZCcj17Sa+no=";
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

  # Tarball bakes build-time preview secrets into prerender-manifest.json
  # and .next/server/preview-props.json; previewModeId gates the proxy's
  # revalidate header. Rotate both at build time with one shared secret
  # set (they must agree). Up to 0.25.0 also rotated at launch, which
  # the read-only store forbids; 0.26.1 dropped runtime rotation.
  postInstall = ''
    export PI_WEB_OUT="$out"
    ${lib.getExe' nodejs "node"} --eval '
      const fs = require("fs");
      const path = require("path");
      const crypto = require("crypto");
      const base = path.join(process.env.PI_WEB_OUT, "lib/node_modules/@agegr/pi-web/.next");
      const secrets = {
        previewModeId: crypto.randomBytes(16).toString("hex"),
        previewModeSigningKey: crypto.randomBytes(32).toString("hex"),
        previewModeEncryptionKey: crypto.randomBytes(32).toString("hex"),
      };
      const manifestPath = path.join(base, "prerender-manifest.json");
      const manifest = JSON.parse(fs.readFileSync(manifestPath, "utf8"));
      manifest.preview = { ...manifest.preview, ...secrets };
      fs.writeFileSync(manifestPath, JSON.stringify(manifest));
      const propsPath = path.join(base, "server/preview-props.json");
      const props = JSON.parse(fs.readFileSync(propsPath, "utf8"));
      fs.writeFileSync(propsPath, JSON.stringify({ ...props, ...secrets }));
    '
  '';

  npmDepsHash = "sha256-RmUqH3Q5IblUIbUTpEY/CLAii9f/FJBroON+dk0Bsv4=";

  meta = {
    description = "Web UI for the pi coding agent";
    homepage = "https://github.com/agegr/pi-web";
    downloadPage = "https://www.npmjs.com/package/@agegr/pi-web";
    license = lib.licenses.mit;
    platforms = nodejs.meta.platforms;
    mainProgram = "pi-web";
  };
})
