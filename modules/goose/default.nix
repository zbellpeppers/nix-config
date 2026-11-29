# Self-maintained Goose definitions — v1.59.0
#
# These replace the nixpkgs versions (1.55.0 at the time of writing) with
# full, verified package definitions so version bumps don't depend on nixpkgs.
#
# Files:
#   goose-cli.nix     — Rust CLI (built from crates/, binary at $out/bin/goose)
#   goose-desktop.nix — Electron app (built from ui/, wraps the CLI into resources/bin)
#
# How to update to a new Goose release:
#   1. Bump `version` in goose-cli.nix (goose-desktop inherits it).
#   2. Set `hash` (src) and `cargoHash` to "" , then build:
#        nix build --impure --expr '(pkgs.callPackage ./modules/goose/goose-cli.nix { })'
#      and copy the "got: sha256-..." values back in.
#      (src hash is the recursive hash of the unpacked tree, NOT the tarball hash.)
#   3. If ui/pnpm-lock.yaml changed, repeat the same for `pnpmDeps.hash` in
#      goose-desktop.nix.
#   4. Watch for changes in: ui/pnpm-workspace.yaml workspace package names,
#      desktop/src/updates.ts & desktop/src/gooseServe.ts (substituteInPlace
#      --replace-fail strings), crates/goose/acp-schema.json & acp-meta.json
#      paths, and electron-forge / @electron/packager patch targets in
#      buildPhase.

{ pkgs, ... }:
let
  goose-cli = pkgs.callPackage ./goose-cli.nix { };
  goose-desktop = pkgs.callPackage ./goose-desktop.nix { inherit goose-cli; };
in
{
  environment.systemPackages = [
    goose-cli
    goose-desktop
  ];
}
