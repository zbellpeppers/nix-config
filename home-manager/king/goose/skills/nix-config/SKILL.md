---
name: nix-config
description: Conventions and commands for the nix-config flake (king) - repo layout, agent rebuilds, ragenix secrets, shed scripting. Use whenever editing anything under ~/nix-config.
---

# nix-config repo workflow

Personal flake monorepo at `~/nix-config`.

## Layout

- `hosts/king/` — NixOS system config for `king` (NixOS x86_64-linux)
- `home-manager/king/` — user (home-manager) config
- `modules/` + `overlays/` — shared modules/overlays; self-maintained packages live in `modules/`
- `secrets/` — ragenix (agenix-compatible) encrypted secrets
- `rebuild.sh` — human activation entrypoint

## Rebuilds

- Agent entrypoint (pre-authorized, passwordless):
  `/run/wrappers/bin/sudo /etc/agent-nix-rebuild <build|dry-build|test|dry-activate>`
  - `build`, `dry-build`, `dry-activate` are inert validation — no activation
  - `test` builds and activates a new generation — ask first
- Human activation: `./rebuild.sh` (`nrs` = switch, `nrt` = test, `nrb` = boot).
  It commits and pushes itself on switch/boot, so git commits stay human-only.
- Never commit, push, or activate unless asked. Commits: descriptive one-line messages, no body.

## Conventions

- Shell is unified on **shed**: login shell and all root-level scripts use `#!/usr/bin/env shed`. Don't introduce fish/xonsh/bash scripts.
- Secrets via ragenix: read from `/run/agenix/<name>`, never commit values, never print secret contents into the transcript.
- The store `sudo` binary is broken (Nix can't permit setuid in the store); always use the setuid wrapper `/run/wrappers/bin/sudo`.
- NixOS store hashes are easiest to find by attempting a build and using the hash in the build log.

## Validation

Validate config changes with `dry-activate` via the agent entrypoint before calling them done.
