---
name: nix-config
description: "Use when editing the nix-config flake."
author: "Zachary Bell Peppers"
version: "1"
metadata:
  hermes:
    tags: [nix, nixos, home-manager, flake]
    related_skills: [ponytail, create-hermes-skills]
---

# nix-config repo workflow

## When to Use

Any time you edit, debug, or validate anything under `~/nix-config` — the repo layout, rebuilds, secrets, shell conventions.

Personal flake monorepo at `~/nix-config`.

**Lix:** this box runs **Lix Stable** as its Nix implementation (via `lixPackageSets.stable.lix`). Every `nix`/`nix-*` command on this system resolves to Lix (`nix eval`, `nix build`, `nix hash path`, `nix-prefetch-url`…). `nixos-rebuild` (nixos-rebuild-ng) is unchanged. The `lix` binary is reserved for custom sub-commands (`lix foo` → `lix-foo`) — don't use it as the CLI.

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

## Hermes

Hermes (the agent) is home-manager-only at `home-manager/king/hermes/`:
`default.nix` — module block (service, settings, MCP servers, documents);
`docs/AGENTS.md` — project context installed into the workspace;
`skins/*.yaml` — custom skins, symlinked into `~/.hermes/skins/` by the same module;
`skills/*/SKILL.md` — custom skills, symlinked into `~/.hermes/skills/<name>/`.

- Custom skills/skins are read from the store at activation and are read-only —
  edit the repo copy, never the live symlink.
- New skill/skin: create the directory under `skills/` or add the `.yaml` under
  `skins/`, then `git add` the new entry — a flake can't see untracked files, so
  the whole evaluation fails until it's tracked. The live copy only refreshes
  on rebuild; an in-flight session keeps its loaded copy until `/new`.
- `services.hermes-agent.documents` installs workspace files (AGENTS.md);
  `hermesHomeFiles` would be the right option for HERMES_HOME files — check
  whether the module supports the shape you want before hand-rolling
  `home.file` (current setup uses `home.file` + directory-driven `mapAttrs`,
  same pattern as skins).
- Smoke test after a rebuild: `readlink -f ~/.hermes/skills/<name>` points at the
  store, and the live `SKILL.md` matches the repo copy.

## Conventions

- Shell is unified on **shed**: login shell and all root-level scripts use `#!/usr/bin/env shed`. Don't introduce fish/xonsh/bash scripts.
- Secrets via ragenix: read from `/run/agenix/<name>`, never commit values, never print secret contents into the transcript.
- The store `sudo` binary is broken (the immutable store can't permit setuid); always use the setuid wrapper `/run/wrappers/bin/sudo`.
- NixOS store hashes are easiest to find by attempting a build and using the hash in the build log.

## Validation

Validate config changes with `dry-activate` via the agent entrypoint before calling them done.
