# Machine

- `king`: NixOS x86_64-linux, Ryzen 9 7950X, 61 GB RAM, Radeon R9700. Personal single-user box.
- Local vLLM ("radiance") at 127.0.0.1:8000 — see ~/nix-config/hosts/king/ai/radiance.

# nix-config repo (~/nix-config)

- Personal flake monorepo: hosts/king = system, home-manager/king = user, modules/ + overlays/ shared.
- The box runs **Nix** as its Nix implementation: every `nix`/`nix-*` command resolves to Nix (`nix eval`, `nix build`, `nix hash path`, `nix-prefetch-url`…). `nixos-rebuild` (nixos-rebuild-ng) is unchanged.
- Shell is unified on **shed** (login shell + primary scripting language; root-level scripts use #!/usr/bin/env shed). Don't introduce fish/bash/xonsh scripts.
- Secrets via ragenix (identical to agenix syntactically): read from /run/agenix/, never commit values, and never print secret contents into the transcript.
- Agent rebuilds (default): `agent-nix-rebuild <build|dry-build>` — run directly as zachary; rootless, a plain `nix build` of the system toplevel from the repo. Works in sandboxes with NoNewPrivs set.
  - `build`/`dry-build` are inert validation — no activation, /etc/nixos untouched.
- Agent rebuilds (root path): `/run/wrappers/bin/sudo /etc/agent-nix-rebuild <build|dry-build>` — nixos-rebuild straight from the repo (`--flake`); works only where the setuid wrapper can escalate (the user's own shell).
- Human activation: ./rebuild.sh (nrs = switch, nrt = test, nrb = boot) — it commits and pushes itself on switch/boot, so switch/boot stay human-only.
- NixOS store hashes are easiest to find by attempting a build and using the hash in the build log.
- **Searching `/nix/store`:** for store paths by name, use **fd** (`fd -H 'pattern' /nix/store`) — sub-second to ~9s wall, always current, no DB to keep in sync. For the inverse — which package provides a file path (`nix-locate 'bin/foo'`) — use **nix-locate** (`programs.nix-index`; `nix-index` builds the DB, `nix-locate` queries it). Both are *path* searches (not content); nix-locate's DB must be built and kept in sync with nixpkgs.

# Common tools

Prefer the modern, faster variants over legacy equivalents:

- Content search: `rg` (ripgrep), not `grep` — parallel, respects `.gitignore`.
- File/path lookup by name: `fd`, not `find` — e.g. `fd -H 'pattern' <dir>`.
- Viewing files: `bat`, not `cat`; listing dirs: `eza`, not `ls` (`--tree`, git status).
- Diffs via `delta` (e.g. `git diff | delta`); disk usage via `dust`, not `du`; JSON/YAML via `jq`/`yq`.

# Working agreements

- Don't ask what this file, the repo or the environment already answer.
- **Never call `sudo` from an agent session** — NoNewPrivs blocks setuid escalation, and plain `sudo` can resolve to a broken store binary. All rebuild/verification paths (including the sudo-needing root path) live in the `nix-verify` skill.
- `agent-nix-rebuild <build|dry-build>` is pre-authorized; any other sudo or system-wide change: confirm first.
- Validate config changes with `agent-nix-rebuild build` (in-sandbox) before calling them done; `test`/`dry-activate` run in your own shell (`nixos-rebuild <cmd> --flake ~/nix-config`).
- Never commit, push, or activate unless asked. Commits (when I commit): descriptive one-line messages, no body.
