
## Maintaining the Goose overlays (overlays/goose.nix + goose-cli.nix + goose-desktop.nix)

Self-maintained since 2026-11-12 (v1.59.0). To bump to a new release:
1. Bump `version` in overlays/goose-cli.nix (goose-desktop inherits it).
2. Set `hash` and `cargoHash` (goose-cli.nix) and `pnpmDeps.hash` (goose-desktop.nix,
   only if ui/pnpm-lock.yaml changed) to `""`, build, and copy the "got: sha256-..." values.
3. Build/verify with the real overlay:
     nix build --impure --expr '
       let nixpkgs = import (nixpkgs path from flake.lock) {
         system = "x86_64-linux";
         config.allowUnfree = true;
         overlays = [ (import ./overlays/goose.nix) ];
       };
       in nixpkgs.goose-desktop
     '
   Hash semantics on this nixpkgs: fetchFromGitHub uses fetchzip, so `hash` is the RECURSIVE
   hash of the unpacked tree (`nix hash path <dir>`), NOT the tarball sha256. `cargoHash` is
   the recursive hash of the vendored crates staging dir. Both "got:" values come from a failed
   build — just use them.
