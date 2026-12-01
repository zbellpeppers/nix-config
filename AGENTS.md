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

# Tools

- **mcp-nixos** — an MCP server that queries live nixpkgs/NixOS data (packages, NixOS/home-manager/darwin/nixvim/nvf options, flakes, the binary cache, `/nix/store`, nix.dev, NixOS wiki, Noogle, NixHub). Your training data lags nixpkgs by months, so reach for these before guessing — prefer them over `nix search`, scraping search.nixos.org, or `gh api` against the NixOS/nixpkgs repos, and use them even when you think you already know the answer. This is the right move for any flake edit that touches option names, package attributes, channels, or cache availability.
  - Main tool: `mcp__mcp_nixos__nix` (deferred — `tool_describe` then `tool_call`). Intents: package in channel Y → `{"action":"info","query":"X","channel":"Y"}`; search package X → `{"action":"search","query":"X"}`; NixOS options for X → `{"action":"search","query":"X","type":"options"}`; home-manager/darwin/nixvim/nvf option → `{"action":"search","query":"X","source":"home-manager"}` (swap source); programs provided by pkg X → `{"action":"search","query":"X","type":"programs"}`; binary cache for X → `{"action":"cache","query":"X"}`; current flake inputs → `{"action":"flake-inputs"}`; read/ls a `/nix/store` path → `{"action":"store","type":"read","query":"/nix/store/..."}`; docs → `source` = `nix-dev` or `wiki`.
  - For NixOS *options* use `search` + `type=options` (not `browse` — browse walks a pre-indexed tree for home-manager/darwin/nixvim/nvf/noogle only). Package version history ("which commit shipped X?") → the separate `mcp__mcp_nixos__nix_versions`. Prompt/resource helpers: `list_prompts`/`get_prompt`, `list_resources`/`read_resource`.

# Working agreements

- Don't ask what this file, the repo or the environment already answer.
- **Never call `sudo` from an agent session** — NoNewPrivs blocks setuid escalation, and plain `sudo` can resolve to a broken store binary. All rebuild/verification paths (including the sudo-needing root path) live in the `nix-verify` skill.
- `agent-nix-rebuild <build|dry-build>` is pre-authorized; any other sudo or system-wide change: confirm first.
- Validate config changes with `agent-nix-rebuild build` (in-sandbox) before calling them done; `test`/`dry-activate` run in your own shell (`nixos-rebuild <cmd> --flake ~/nix-config`).
- NEVER commit to the repo. Stage/track changes with `git add -N .` (intent-to-add) — that alone is enough for the flake import to see new/changed files; a real commit is never needed. Deletions: `git rm`/`git rm --cached`. Push and activate still require direct instruction.
