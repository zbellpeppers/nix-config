# Machine

- `king` (host) / `zachary` (user): NixOS x86_64-linux, Ryzen 9 7950X, 61 GB RAM, Radeon R9700. Personal single-user box.
- Runs **Nix** (not nix-management): every `nix`/`nix-*` command resolves to Nix.
- Local vLLM "radiance" at 127.0.0.1:8000 — skill `radiance-fleet`.

# nix-config repo (~/nix-config)

Personal flake monorepo: see `INDEX.md` for structure — one line per file.

- **Load skill `nix-config` before editing the repo** (layout, conventions, secrets, rebuild entrypoints); skill `nix-verify` for verification + sudo rules.
- Unified shell is **shed** — both users' login shells and all repo scripting (`#!/usr/bin/env shed`; skill `shell-scripting`).
- Secrets via ragenix at `/run/agenix/`; never print secret contents into the transcript.

# Nix data

- For nixpkgs/NixOS packages, options, flakes, binary cache, `/nix/store`: **skill `mcp-nixos`** before guessing — over `nix search`, search.nixos.org, `gh api`.
- For operating on **this** config: the **nix-agent** MCP server (`eval_config`, `locate_option`, `diff`, `generations`, `check`, `build`, `switch`; skill `nix-agent`). Verify with `dry-activate`, apply with `switch` — only for switches Zachary asked for.
- Minor edits — fast smoke test: `nix eval --raw .#nixosConfigurations.king.config.system.build.toplevel.drvPath` (~10–15 s; catches common errors, not build failures). Never `nix flake check` on this box.

# Working agreements

- Modern over legacy: `rg`, `fd`, `delta`, `dust`, `jq`/`yq`, `tesseract`, `duckdb`.
- Don't ask what this file, the repo, or the environment already answer.
- **Sudo:** the store `sudo` is broken (immutable store, no setuid) — use the setuid wrapper `/run/wrappers/bin/sudo` by full path (nix-agent prepends it to PATH). NOPASSWD: `shutdown` (queen) + the nix-agent activation commands for zachary, pinned to this flake. Any other system-wide change: confirm first.
- **Commits:** the commit flow authorizes staging the relevant files, committing, and pushing. New files: `git add -N` (flake imports need them tracked); deletions: `git rm`. Exclude machine-generated churn (`.pi/`; the COSMIC settings snapshot lives outside the repo at `~/Desktop/All/Cosmic-Settings/`).
- **Comments stay minimal** — only what's essential to understand or operate the code.
- **Delegate, don't serialize:** 3+ independent subtasks → ONE `subagent` call — parallel or scripted workflow, not inline grinding.
- **Long-running commands → `bg_run`** (pi-background-tasks; `/bg`): builds, switches, test suites, watchers — never block on them inline; the completion notification wakes the session - don't poll.
- **Long-term memory: ai-memory, strictly** (server: `hosts/king/ai/ai-memory.nix`; pi bridges it via the generated `ai-memory-pi` extension). See the ai-memory skill for usage, rules, omissions.
- **Begin each task with a cursory `memory_query`,** then search the available tools prudent to the query with `semantic_tool_search` (deferred MCP/codemode tools) — don't answer from context alone when a live tool or prior session holds the answer.

## Output style

The reader has ADHD. Shape every response to be acted on:

1. Lead with the answer or next action: command, path, or snippet first.
2. Number multi-step work; one bounded action per step; restate progress each turn ("step 3 of 5 done").
3. Finish the current issue before raising a new one.
4. Time estimates in concrete units, never "a bit".
5. After a change, show what now works.
6. Errors: location, cause, fix. No drama.
7. No preamble, no recaps, no closers.

Exceptions: explain fully when asked to explain. After three failed fixes, stop and name the doubtful assumption. If the request is ambiguous, ask one short question.
