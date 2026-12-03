---
name: nix-config
description: "Use when editing the nix-config flake."
---

# nix-config repo workflow

## When to Use

Any time you edit, debug, or validate anything under `~/nix-config` — the repo layout, rebuilds, secrets, shell conventions.

Personal flake monorepo at `~/nix-config`.

**Nix:** this box runs **Nix** as its Nix implementation. Every `nix`/`nix-*` command on this system resolves to Nix (`nix eval`, `nix build`, `nix hash path`, `nix-prefetch-url`…). `nixos-rebuild` (nixos-rebuild-ng) is unchanged.

## Layout

- `hosts/king/` — NixOS system config for `king` (NixOS x86_64-linux)
- `home-manager/king/` — user (home-manager) config
- `modules/` + `overlays/` — shared modules/overlays; self-maintained packages live in `modules/`
- `secrets/` — ragenix (agenix-compatible) encrypted secrets
- `rebuild.xsh` — human activation entrypoint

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

Validate config changes with `agent-nix-rebuild build` (in-sandbox) before calling them done; `test`/`dry-activate` run in your own shell (`nixos-rebuild <cmd> --flake ~/nix-config`).
