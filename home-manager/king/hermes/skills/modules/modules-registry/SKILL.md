---
name: modules-registry
description: "Use when adding a module or package to ~/nix-config/modules."
author: "Zachary Bell Peppers"
version: "1"
metadata:
  hermes:
    tags: [nix, nix-config, modules]
    related_skills: [nix-config]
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

## Adding a new module/package

1. Create `modules/<name>/default.nix`.
2. Add one line to `modules/default.nix`.
3. `git add -N` the new directory — a flake can't see untracked files, so
   evaluation fails until it's tracked.

## Pitfalls

- Don't import module subdirectories by relative path from call sites —
  always go through `modules.<name>` so the registry stays the single
  source of truth.
