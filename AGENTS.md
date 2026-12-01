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
- **Searching `/nix/store`:** don't walk it — `nix-index <pattern>` (paths) and `nix-grep <pattern>` (file contents) hit a precomputed DB (`programs.nix-index`) and return instantly instead of scanning ~85k paths.

# Tools

- **mcp-nixos** — an MCP server that queries live nixpkgs/NixOS data (packages, NixOS/home-manager/darwin/nixvim/nvf options, flakes, the binary cache, `/nix/store`, nix.dev, NixOS wiki, Noogle, NixHub). Your training data lags nixpkgs by months, so reach for these before guessing — prefer them over `nix search`, scraping search.nixos.org, or `gh api` against the NixOS/nixpkgs repos, and use them even when you think you already know the answer. This is the right move for any flake edit that touches option names, package attributes, channels, or cache availability.
  - Main tool: `mcp__mcp_nixos__nix` (deferred — `tool_describe` then `tool_call`). Intents: package in channel Y → `{"action":"info","query":"X","channel":"Y"}`; search package X → `{"action":"search","query":"X"}`; NixOS options for X → `{"action":"search","query":"X","type":"options"}`; home-manager/darwin/nixvim/nvf option → `{"action":"search","query":"X","source":"home-manager"}` (swap source); programs provided by pkg X → `{"action":"search","query":"X","type":"programs"}`; binary cache for X → `{"action":"cache","query":"X"}`; current flake inputs → `{"action":"flake-inputs"}`; read/ls a `/nix/store` path → `{"action":"store","type":"read","query":"/nix/store/..."}`; docs → `source` = `nix-dev` or `wiki`.
  - For NixOS *options* use `search` + `type=options` (not `browse` — browse walks a pre-indexed tree for home-manager/darwin/nixvim/nvf/noogle only). Package version history ("which commit shipped X?") → the separate `mcp__mcp_nixos__nix_versions`. Prompt/resource helpers: `list_prompts`/`get_prompt`, `list_resources`/`read_resource`.

# sudo quirk (important)

- Store `sudo` binary (`/run/current-system/sw/bin/sudo`) is unusable: the immutable store can't permit setuid, so it errors "sudo must be owned by uid 0 and have the setuid bit set". Never call it.
- Working sudo = setuid wrapper `/run/wrappers/bin/sudo` (4511). shed doesn't source /etc/profile and agent sessions are non-login, with a harness PATH lacking /run/wrappers/bin, so plain `sudo` can resolve to the broken store binary — prefer `/run/wrappers/bin/sudo` for any sudo call. If plain `sudo` errors with the setuid message, call `/run/wrappers/bin/sudo`.
- Agent sandboxes (this kind of session) run with NoNewPrivs set — setuid wrappers (sudo, /etc/agent-nix-rebuild) cannot escalate at all, sudo fails with `no new privileges flag is set`. In that case don't try sudo: run the agent rebuild rootless (`agent-nix-rebuild` directly). The root path remains for the user's own shell.
- sudoers rule: `/etc/agent-nix-rebuild` is NOPASSWD for zachary; the wrapper runs it as root → `nixos-rebuild --flake ~/nix-config` (no /etc/nixos sync).

# Working agreements

- Don't ask what this file, the repo or the environment already answer.
- `agent-nix-rebuild <build|dry-build>` is pre-authorized; any other sudo or system-wide change: confirm first.
- Validate config changes with `agent-nix-rebuild build` (in-sandbox) before calling them done; `test`/`dry-activate` run in your own shell (`nixos-rebuild <cmd> --flake ~/nix-config`).
- NEVER commit to the repo. Stage/track changes with `git add -N .` (intent-to-add) — that alone is enough for the flake import to see new/changed files; a real commit is never needed. Deletions: `git rm`/`git rm --cached`. Push and activate still require direct instruction.
