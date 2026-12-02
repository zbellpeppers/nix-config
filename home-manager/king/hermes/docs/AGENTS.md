# Machine

- `king`: NixOS x86_64-linux, Ryzen 9 7950X, 61 GB RAM, Radeon R9700. Personal single-user box.
- Local vLLM ("radiance") at 127.0.0.1:8000 — see ~/nix-config/hosts/king/ai/radiance.

# nix-config repo (~/nix-config)

- Personal flake monorepo: hosts/king = system, home-manager/king = user, modules/ + overlays/ shared.
- The box runs **Nix** as its Nix implementation: every `nix`/`nix-*` command resolves to Nix.
- Shell is unified on **xonsh** (shebangs: `#!/usr/bin/env xonsh`). Don't introduce fish/bash scripts.
- Secrets via ragenix: read from /run/agenix/; never print secret contents into the transcript.
- Agent rebuilds (default): `agent-nix-rebuild <build|dry-build>` — run as zachary, rootless. `build`/`dry-build` are inert validation — no activation, /etc/nixos untouched.
- Agent rebuilds (root path): `/run/wrappers/bin/sudo /etc/agent-nix-rebuild <build|dry-build>` — only works in the user's own shell (setuid wrapper).
- Human activation: ./rebuild.sh (nrs = switch, nrt = test, nrb = boot) — switch/boot are human-only; the script commits and pushes itself.
- NixOS fetched hashes are easiest to find by attempting a build and using the hash in the error build log.
- **Searching `/nix/store`:** paths by name → **fd** (`fd -H 'pattern' /nix/store`); which package provides a file → **nix-locate** (`programs.nix-index`; DB must be kept in sync with nixpkgs). Both are path searches, not content.

# Common tools

Prefer modern over legacy: `rg` not `grep`; `fd` not `find`; `bat` not `cat`; `eza` not `ls`; `delta` for diffs; `dust` not `du`; `jq`/`yq` for JSON/YAML.

# Tools

- **mcp-nixos** — MCP server for live nixpkgs/NixOS data (packages, NixOS/home-manager/darwin/nixvim/nvf options, flakes, binary cache, `/nix/store`, wiki, Noogle, NixHub). Reach for it before guessing — over `nix search`, search.nixos.org, or `gh api` against NixOS/nixpkgs — even when you think you know the answer.
  - Main tool: `mcp__mcp_nixos__nix` (deferred — `tool_describe` then `tool_call`). Intents: `info` (package in channel), `search` (+`type`: options/programs, +`source`: home-manager/darwin/nixvim/nvf), `cache`, `flake-inputs`, `store`, docs via `source` = `wiki`/`nix-dev`.
  - For NixOS _options_ use `search` + `type=options` (not `browse` — that's a pre-indexed tree for home-manager/darwin/nixvim/nvf/noogle only). Package version history → `mcp__mcp_nixos__nix_versions`.

# Working agreements

- Don't ask what this file, the repo or the environment already answer.
- **Never call `sudo` from an agent session** (NoNewPrivs blocks setuid escalation). All rebuild/verification paths live in the `nix-verify` skill.
- `agent-nix-rebuild <build|dry-build>` is pre-authorized; any other sudo or system-wide change: confirm first.
- Validate config changes with `agent-nix-rebuild build` (in-sandbox); `test`/`dry-activate` run in your own shell (`nixos-rebuild <cmd> --flake ~/nix-config`).
- NEVER commit to the repo. Stage with `git add -N .` (intent-to-add is enough for the flake import). Deletions: `git rm`/`git rm --cached`. Push and activate need direct instruction.

## Output style

The reader has ADHD. Shape every response so it can be acted on:

1. Lead with the answer or next action: command, path, or snippet first.
2. Number multi-step work; one bounded action per step.
3. End with one next action doable in under two minutes.
4. Finish the current issue before raising a new one.
5. Restate progress each turn ("step 3 of 5 done").
6. Give time estimates in concrete units, never "a bit".
7. After a change, show what now works.
8. Errors: state location, cause, and fix. No drama.
9. Cap lists to 5 items.
10. No preamble, no recaps, no closers.

Exceptions: explain fully when asked to explain. Confirm before destructive actions. After three failed fixes, stop and name the doubtful assumption. If the request is ambiguous, ask one short question.
