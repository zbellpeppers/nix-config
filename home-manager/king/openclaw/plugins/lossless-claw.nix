# lossless-claw — hand-packaged OpenClaw runtime plugin (route A).
#
# @martian-engineering/lossless-claw is NOT in nix-openclaw's generated
# catalog, and it ships a real runtime dependency (@sinclair/typebox)
# without a bundled node_modules or npm-shrinkwrap.json — which the
# nix-openclaw runtime-plugin installer rejects. So we package it by hand:
# two pinned npm tarballs, unpacked, typebox placed under node_modules/,
# and the OpenClaw peer linked the same way the official installer does
# (node_modules/openclaw -> <gateway>/lib/openclaw). No npm at build time.
#
# Bump = change version + both hashes (nix hash file <tarball>).
{
  pkgs,
  openclawPackage,
}:

let
  version = "1.2.0";
  pluginTarball = pkgs.fetchurl {
    url = "https://registry.npmjs.org/@martian-engineering/lossless-claw/-/lossless-claw-${version}.tgz";
    hash = "sha256-aqyYFsa2GSWoV3hQ5Qt2Qq6RIPVKyKxy6o8KxbTTwNk=";
  };
  typebox = pkgs.stdenvNoCC.mkDerivation {
    pname = "@sinclair-typebox";
    version = "0.34.48";
    src = pkgs.fetchurl {
      url = "https://registry.npmjs.org/@sinclair/typebox/-/typebox-0.34.48.tgz";
      hash = "sha256-817UtyKPn+qyrLeUWc2G/J53UitYXt7sz9ahcChWvgQ=";
    };
    sourceRoot = "package";
    nativeBuildInputs = [ pkgs.bash ];
    installPhase = "cp -r . $out";
  };
in
pkgs.stdenvNoCC.mkDerivation {
  pname = "openclaw-plugin-lossless-claw";
  inherit version;
  src = pluginTarball;
  sourceRoot = "package";
  nativeBuildInputs = [ pkgs.bash ];
  installPhase = ''
    cp -r . $out
    # Runtime dependency (the only one: typebox has no deps of its own)
    mkdir -p $out/node_modules/@sinclair
    cp -r ${typebox} $out/node_modules/@sinclair/typebox
    # OpenClaw peer (dist/index.js does: import("openclaw/plugin-sdk/..."))
    mkdir -p $out/node_modules
    ln -s ${openclawPackage}/lib/openclaw $out/node_modules/openclaw
  '';
}
