# Machine

# Machine

- `king`: NixOS x86_64-linux, Ryzen 9 7950X, 61 GB RAM, Radeon R9700. Personal single-user box.
- Local vLLM ("radiance") at 127.0.0.1:8000 — see ~/nix-config/hosts/king/ai/radiance.

# nix-config repo (~/nix-config)

- Personal flake monorepo: hosts/king = system, home-manager/king = user, modules/ + overlays/ shared.
- The box runs **Lix Stable** as its Nix implementation (`lixPackageSets.stable.lix`): every `nix`/`nix-*` command on this system resolves to Lix (`nix eval`, `nix build`, `nix hash path`, `nix-prefetch-url`…). `nixos-rebuild` (nixos-rebuild-ng) is unchanged. The `lix` binary is reserved for custom sub-commands (`lix foo` → `lix-foo`) — don't use it as the CLI.
- Shell is unified on shed (login shell + all root-level scripts use #!/usr/bin/env shed). Don't introduce fish/xonsh/bash scripts.
- Secrets via ragenix (identical to agenix syntactically): read from /run/agenix/, never commit values, and never print secret contents into the transcript.
- Agent rebuilds (default): `agent-nix-rebuild <build|dry-build>` — run directly as zachary; rootless, a plain `nix build` of the system toplevel from the repo. Works in sandboxes with NoNewPrivs set.
  - `build`/`dry-build` are inert validation — no activation, /etc/nixos untouched.
  - `dry-activate`/`test` need root (switch-to-configuration is root-only) and are refused gracefully rootless — run `nixos-rebuild <cmd> --flake ~/nix-config` in your own shell; activation stays human-only via ./rebuild.sh.
- Agent rebuilds (root path): `/run/wrappers/bin/sudo /etc/agent-nix-rebuild <build|dry-build|test|dry-activate>` — nixos-rebuild straight from the repo (`--flake`); works only where the setuid wrapper can escalate (the user's own shell).
- Human activation: ./rebuild.sh (nrs = switch, nrt = test, nrb = boot) — it commits and pushes itself on switch/boot, so switch/boot stay human-only.
- NixOS store hashes are easiest to find by attempting a build and using the hash in the build log.

# sudo quirk (important)

- Store `sudo` binary (`/run/current-system/sw/bin/sudo`) is unusable: the immutable store can't permit setuid, so it errors "sudo must be owned by uid 0 and have the setuid bit set". Never call it.
- Working sudo = setuid wrapper `/run/wrappers/bin/sudo` (4511). shed doesn't source /etc/profile and agent sessions are non-login, with a harness PATH lacking /run/wrappers/bin, so plain `sudo` can resolve to the broken store binary — prefer `/run/wrappers/bin/sudo` for any sudo call. If plain `sudo` errors with the setuid message, call `/run/wrappers/bin/sudo`.
- Agent sandboxes (this kind of session) run with NoNewPrivs set — setuid wrappers (sudo, /etc/agent-nix-rebuild) cannot escalate at all, sudo fails with `no new privileges flag is set`. In that case don't try sudo: run the agent rebuild rootless (`agent-nix-rebuild` directly). The root path remains for the user's own shell.
- sudoers rule: `/etc/agent-nix-rebuild` is NOPASSWD for zachary; the wrapper runs it as root → `nixos-rebuild --flake ~/nix-config` (no /etc/nixos sync).

# Working agreements

- Don't ask what this file, the repo or the environment already answer.
- `agent-nix-rebuild <build|dry-build>` is pre-authorized; any other sudo or system-wide change: confirm first.
- Validate config changes with `agent-nix-rebuild build` (in-sandbox) before calling them done; `dry-activate`/`test` run in the user's shell.
- Never commit, push, or activate unless asked. Commits (when I commit): descriptive one-line messages, no body.
