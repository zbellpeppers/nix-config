---
name: modules-registry
description: "Use when adding a module or package to ~/nix-config/modules, or self-maintaining a package ahead of nixpkgs. Trigger signals: 'add a module', 'modules registry', 'self-maintained package', 'without waiting on nixpkgs', 'package not in nixpkgs', 'no overlay'."
---

# modules registry

## When to Use

Creating a new self-maintained module or package under `~/nix-config/modules/`,
or figuring out how the `modules.<name>` bindings work.

## The pattern

`modules/default.nix` is the central registry for everything in that
directory. Each key maps to the `default.nix` entrypoint of a subdirectory.
Some entrypoints are NixOS modules (conf-to-nix, nix-iso); others are package
definitions (exiled-exchange, scalpel, dropshade, ...).

The registry is exposed via `specialArgs`, so it's available as a bare
`modules` binding in every module. Reference it as `modules.<name>`:

- NixOS module: `modules.conf-to-nix`
- package: `modules.scalpel` (in `environment.systemPackages`)

No call sites ever need to know about the relative path.

**Home-manager side:** `modules` is passed in the NOS `specialArgs`
(`hosts/default.nix` mkHost) but was historically NOT in the
home-manager `extraSpecialArgs`. To use `modules.<name>` from a
home-manager module you must add `modules` to the HM `extraSpecialArgs`
in `hosts/default.nix` (it is now wired).

## Adding a new module/package

1. Create `modules/<name>/default.nix`.
2. Add one line to `modules/default.nix`.
3. `git add -N` the new directory — a flake can't see untracked files, so
   evaluation fails until it's tracked.

## Pitfalls

- Don't import module subdirectories by relative path from call sites —
  always go through `modules.<name>` so the registry stays the single
  source of truth.

## Self-maintaining a package ahead of nixpkgs (no overlay)

Pattern proven with `pi-coding-agent` (track upstream releases without
waiting on nixpkgs):

1. Copy nixpkgs' `package.nix` into `modules/<name>/default.nix`
   (`buildNpmPackage` etc.) and register it in `modules/default.nix`.
2. Don't overlay it — point the program's package option at the
   derivation instead: nixpkgs/home-manager module options like
   `programs.pi-coding-agent.package` are `mkPackageOption`, so
   `programs.pi-coding-agent.package = pkgs.callPackage
   modules.pi-coding-agent { };` in the HM config replaces the
   nixpkgs package with zero overlay machinery. (Verify the option
   exists by grepping the module source in the nixpkgs store path.)
3. Build standalone to fill/verify hashes:
   `nix build --impure --no-link --print-build-logs --expr 'let flake =
   builtins.getFlake (toString ./.); pkgs =
   flake.inputs.nixpkgs.legacyPackages.x86_64-linux;
   in pkgs.callPackage ./modules/<name> { }'`
   — a failed build prints the expected hash. `installCheckPhase`
   (`pi --version`) then passes inside the build.
4. Confirm the wiring: `nix eval --raw
   .#nixosConfigurations.king.config.home-manager.users.zachary.programs.<prog>.package`
   resolves to the store path, plus the usual toplevel eval smoke.
