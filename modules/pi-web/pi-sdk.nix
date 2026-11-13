# The Pi npm SDK package root for pi-web (PI_WEB_PI_PACKAGE_DIR).
#
# pi-web imports the agent SDK (createAgentSession etc.) from a directory
# whose package.json is named @earendil-works/pi-coding-agent. The
# published npm tarball is exactly that root (package.json + prebuilt
# dist/ + docs), but its dependencies are not bundled — a production
# `npm install` resolves them (pi-ai, pi-schema, photon-node, quickjs-wasi,
# ...). The nixpkgs pi-coding-agent package cannot be used instead: its
# node_modules tree is pruned (e.g. missing @earendil-works/pi-schema).
#
# How to update:
#   1. Bump `version` below; set `src.hash` and `npmDepsHash` to "".
#   2. Build:
#        nix build --impure --no-link --expr 'let f = builtins.getFlake (toString ./.); in f.nixosConfigurations.king.pkgs.callPackage ./modules/pi-web/pi-sdk.nix { }'
#      and copy the "got: sha256-..." values back in.
#      If node_modules changed shape, regenerate pi-sdk-lock.json:
#        tar xzf <tarball> && cd package && npm install --package-lock-only --omit=dev
#        cp package-lock.json ../../<repo>/modules/pi-web/pi-sdk-lock.json
#   3. Keep the version in sync with the installed `pi` CLI (hosts/king/ai).

{
  lib,
  buildNpmPackage,
  fetchurl,
  nodejs_22,
  node-gyp,
  python3,
  pkg-config,
  stdenv,
}:

let
  nodejs = nodejs_22;
in
buildNpmPackage (finalAttrs: {
  pname = "pi-sdk";
  version = "1.5.2";

  src = fetchurl {
    url = "https://registry.npmjs.org/@earendil-works/pi-coding-agent/-/pi-coding-agent-${finalAttrs.version}.tgz";
    hash = "sha256-aRveGGJztFfZ0cQdD9R7V4U7XoXe0a3Rofa3jmbCYfQ=";
  };

  # The npm-deps prefetcher requires a lock file; the tarball ships none.
  postPatch = ''
    cp ${./pi-sdk-lock.json} package-lock.json
  '';

  # Production deps only; dist/ is prebuilt in the tarball.
  npmFlags = [
    "--no-audit"
    "--no-fund"
    "--omit=dev"
  ];

  dontNpmBuild = true;

  npmDepsHash = "sha256-p5mNw6h1D8hdliKgbRE9K8oxaxxoY6Hv1jtZtJSj4JA=";

  nativeBuildInputs = [
    node-gyp
    nodejs
    pkg-config
    python3
    stdenv.cc
  ];

  installPhase = ''
    runHook preInstall

    # The unpacked tree (package.json + dist/ + node_modules/) *is* the
    # SDK package root that pi-web wants.
    mkdir -p $out
    cp -r ./* $out/

    runHook postInstall
  '';

  meta = {
    description = "Pi coding agent npm SDK package root (runtime deps for pi-web)";
    homepage = "https://github.com/earendil-works/pi";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
  };
})
