# @jmfederico/pi-web — Web UI / remote-first runtime for the Pi coding agent.
#
# Builds the published npm package. The tarball ships a prebuilt dist/, so
# npmFlags installs only runtime deps (--omit=dev) and npmBuildHook skips
# the package's own `npm run build` (tsc + vite). node-pty is an
# optionalDependency that compiles a native module, hence node-gyp & C toolchain.
#
# How to update to a new pi-web release:
#   1. Bump `version` below; set `src.hash` and `npmDepsHash` to "" (keep
#      the "sha256-" prefix on npmDepsHash).
#   2. Build with:
#        nix build --impure --expr 'let f = builtins.getFlake (toString ./.); in f.nixosConfigurations.king.pkgs.callPackage ./modules/pi-web/pi-web.nix { }'
#      and copy the "got: sha256-..." values back in (src hash is the
#      registry tarball hash).
#   3. Watch for launcher script changes (dist/bin/*.sh) — the wrappers in
#      installPhase set PI_WEB_RUNTIME=node so the launchers use the pinned
#      nodejs from PATH.

{
  lib,
  buildNpmPackage,
  fetchurl,
  makeWrapper,
  nodejs_22,
  node-gyp,
  stdenv,
  python3,
  pkg-config,
  gitMinimal,
}:

let
  nodejs = nodejs_22;
in
buildNpmPackage (finalAttrs: {
  pname = "pi-web";
  version = "1.202611.3";

  src = fetchurl {
    url = "https://registry.npmjs.org/@jmfederico/pi-web/-/pi-web-${finalAttrs.version}.tgz";
    hash = "sha256-fngEKh74tG/WABhYPUCxKEm04cQuH0HxX+sy6alLOi4=";
  };

  # Runtime deps only; the tarball is prebuilt so devDeps are irrelevant.
  npmFlags = [
    "--no-audit"
    "--no-fund"
    "--omit=dev"
  ];

  # The published tarball has no package-lock.json, but the npm deps
  # prefetcher requires one. The vendored lock was generated with
  # `npm install --package-lock-only --omit=dev` from the package dir.
  postPatch = ''
    cp ${./package-lock.json} package-lock.json
  '';

  # dist/ is already built in the published tarball; nothing to compile.
  dontNpmBuild = true;

  npmDepsHash = "sha256-He4BXgJdgf38TJjyBye53gCy79hQk0ZlsPMjeW/J2bE=";

  nativeBuildInputs = [
    makeWrapper
    node-gyp
    nodejs
    pkg-config
    python3
    stdenv.cc
  ];

  # The package's `prepare` script (git hook install) runs during npm
  # install of the root project.
  buildInputs = [ gitMinimal ];

  installPhase = ''
    runHook preInstall

    mkdir -p $out/lib/pi-web
    cp -r ./* $out/lib/pi-web/

    # The dist/bin/*.sh launchers are shell scripts (shebang already
    # patched by stdenv); they locate node from PATH and exec the
    # prebuilt JS. Wrap them directly.
    for bin in pi-web pi-web-server pi-web-sessiond; do
      makeWrapper $out/lib/pi-web/dist/bin/$bin.sh $out/bin/$bin \
        --set PI_WEB_RUNTIME node \
        --set PI_WEB_SKIP_VERSION_CHECK 1 \
        --prefix PATH : ${lib.makeBinPath [ nodejs gitMinimal python3 ]}
    done

    runHook postInstall
  '';

  meta = {
    description = "Web UI and remote-first runtime for the Pi coding agent";
    homepage = "https://pi-web.dev";
    changelog = "https://github.com/jmfederico/pi-web/releases/tag/${finalAttrs.version}";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "pi-web";
  };
})
