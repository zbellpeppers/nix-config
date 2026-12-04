---
name: nix-config
description: "Use when editing the nix-config flake: flake.nix inputs, host registry, adding a host, flake refactor, 'flake check', 'nixpkgs.follows', lock update. Trigger signals: 'add a host', 'flake inputs', 'restructure flake', 'eval check'."
---

# nix-config repo workflow

## When to Use

Any time you edit, debug, or validate anything under `~/nix-config` — the repo layout, rebuilds, secrets, shell conventions.

Personal flake monorepo at `~/nix-config`.

**Nix:** this box runs **Nix** as its Nix implementation. Every `nix`/`nix-*` command on this system resolves to Nix (`nix eval`, `nix build`, `nix hash path`, `nix-prefetch-url`…). `nixos-rebuild` (nixos-rebuild-ng) is unchanged.

## Layout

- `flake.nix` — inputs (grouped by role, each with `nixpkgs.follows` where upstream carries a nixpkgs input) + `nixosConfigurations = hosts` + `checks.x86_64-linux.eval`
- `hosts/default.nix` — the flake's entry factory: `mkHost` + a `hosts` registry attrset (one entry per machine). Adding a machine = one registry entry + `hosts/<hostname>/`; an eval-time assert fails if the dir is missing/untracked. Don't preemptively split `mkHost` into its own file — wait until host #2 exists (trigger-based refactor).
- `hosts/king/` — NixOS system config for `king` (NixOS x86_64-linux)
- `home-manager/king/` — user (home-manager) config
- `modules/` + `overlays/` — shared modules/overlays; self-maintained packages live in `modules/`
- `secrets/` — ragenix (agenix-compatible) encrypted secrets
- `rebuild.xsh` — human activation entrypoint

## Eval smoke test & follows

- `nix flake check` (or building `checks.x86_64-linux.eval`) evaluates every host's toplevel drvPath without building — a cheap pre-rebuild check that catches module errors (bad option, missing import, type clash). Run it before `dry-activate`.
- `nixpkgs.follows = "nixpkgs"` on an input is only valid if that input's own flake declares a `nixpkgs` input — verify against the upstream flake.nix before adding it. After adding/removing any `follows`, refresh the lock: `nix flake lock --update-input <name>` (one call per changed input), then re-eval.

## Rebuilds

- Agent entrypoint (pre-authorized, passwordless):
  `/run/wrappers/bin/sudo /etc/agent-nix-rebuild <build|dry-build>`
  - `build`, `dry-build` are inert validation — no activation
  - `test`/`dry-activate` build and/or activate a new generation — run in your own shell (`nixos-rebuild <cmd> --flake ~/nix-config`), ask first
- Human activation: `./rebuild.xsh` (`nrs` = switch, `nrt` = test, `nrb` = boot).
  It commits and pushes itself on switch/boot, so git commits stay human-only.
- Never commit, push, or activate unless asked. Commits: descriptive one-line messages, no body.

## Conventions

- Shell is unified on **xonsh**: login shell and primary scripting language; root-level scripts use `#!/usr/bin/env xonsh`. Don't introduce fish/bash scripts.
- Secrets via ragenix: read from `/run/agenix/<name>`, never commit values, never print secret contents into the transcript.
- The store `sudo` binary is broken (the immutable store can't permit setuid); always use the setuid wrapper `/run/wrappers/bin/sudo`.
- NixOS store hashes are easiest to find by attempting a build and using the hash in the build log.
- **Searching `/nix/store`:** for store paths by name, use **fd** (`fd -H 'pattern' /nix/store`) — sub-second to ~9s wall, always current, no DB to keep in sync. For the inverse — which package provides a file path (`nix-locate 'bin/foo'`) — use **nix-locate** (`programs.nix-index`; `nix-index` builds the DB, `nix-locate` queries it). Both are *path* searches (not content); nix-locate's DB must be built and kept in sync with nixpkgs.

## Validation

Validate config changes with `agent-nix-rebuild build` (in-sandbox) before calling them done; `test`/`dry-activate` run in your own shell (`nixos-rebuild <cmd> --flake ~/nix-config`). Primary pre-authorized check is `sudo /etc/agent-nix-rebuild dry-activate` (see skill `nix-verify`).

## Large refactors (draft-first)

For repo-wide restructuring (flake inputs, host layout):
1. Write drafts to `~/nix-config/draft/` — originals untouched until the user approves.
2. `git add -N draft/...` then `nix-instantiate --parse <file>` for a syntax check on each draft (untracked files are invisible to flake eval otherwise).
3. Swap in (`cp`), refresh `flake.lock` for any input changes, delete `draft/` (`git reset -- draft && rm -rf draft`).
4. Verify with `sudo /etc/agent-nix-rebuild dry-activate`; report the "would change" list to the user.
