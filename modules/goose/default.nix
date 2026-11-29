# Self-maintained Goose definitions — v1.61.1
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
#   2. Run modules/goose/update-hashes.sh — it fetches the src hash directly
#      (nix-prefetch-url) and the cargoHash / pnpmDeps hash via the vendor /
#      pnpm fetchers, then writes all three back into the .nix files. No
#      compilation happens.
#   3. Watch for changes in: ui/pnpm-workspace.yaml workspace package names,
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
