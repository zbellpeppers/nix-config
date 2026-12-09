# Machine

- `king` (host) `zachary` (user): NixOS x86_64-linux, Ryzen 9 7950X, 61 GB RAM, Radeon R9700. Personal single-user box.
- The box runs **Nix** as its Nix implementation: every `nix`/`nix-*` command resolves to Nix.
- Local vLLM "radiance" at 127.0.0.1:8000 — fleet/config detail: skill `radiance-fleet`.

# nix-config repo (~/nix-config)

Personal flake monorepo: `hosts/king` = system, `home-manager/king` = user, `modules/` + `overlays/` = shared.

- **Repo map: `INDEX.md`** — one line per host/module/home-manager file (what it configures, where). Read it before exploring the tree to find "where does X live"; it beats grep-scanning. Maintenance is owned by the self-review pass.
- **Load skill `nix-config` before editing the repo** — layout, conventions, secrets, rebuild entrypoints, store search, hash tips all live there.
- **Load skill `nix-verify`** for rebuild verification and sudo rules.
- The unified shell is **shed** — both users' login shells and all repo scripting (`#!/usr/bin/env shed`). (shed config: `home-manager/common/configs/shed/default.nix`; skill: `home-manager/king/pi/skills/code/shell-scripting`.)
- Secrets via ragenix at `/run/agenix/`; never print secret contents into the transcript.

# Nix data

For nixpkgs/NixOS packages, options, flakes, binary cache, `/nix/store`: **skill `mcp-nixos`** (live MCP data) — reach for it before guessing, over `nix search`, search.nixos.org, `gh api`.

For operating on **this** config (not nixpkgs): the **nix-agent** MCP server — `eval_config`, `locate_option`, `diff`, `generations`, `check` (lint / dry-build / dry-activate), `build`, `switch`. **Activation runs via nix-agent**: verify with `dry-activate`, apply with `switch` — confirm a switch Zachary hasn't asked for (soul.md). `./rebuild.sh` remains the human entrypoint. Tool surface: skill `nix-agent`; sudo detail: skill `nix-verify`.

# Working agreements

- Prefer modern over legacy: `rg` not `grep`; `fd` not `find`; `delta` for diffs; `dust` not `du`; `jq`/`yq` for JSON/YAML; `tesseract` for OCR; `duckdb` for ad-hoc SQL.
- Don't ask what this file, the repo, or the environment already answer.
- **Sudo from agent sessions.** The store `sudo` binary is broken (immutable store, no setuid); use the setuid wrapper `/run/wrappers/bin/sudo` by full path (nix-agent's PATH is prepended with it — see `home-manager/king/pi/default.nix`). NOPASSWD rules: `shutdown` (queen) and the nix-agent activation commands for zachary, pinned to this flake. Any other sudo or system-wide change: confirm first.
- **Verify config changes with nix-agent** (rootless: `check dry-build` + `diff`). For minor edits, the fast smoke test is `nix eval --raw .#nixosConfigurations.king.config.system.build.toplevel.drvPath` (~10–15 s; catches syntax/import/option errors, not build failures). Do NOT use `nix flake check` on this box. Detail: skill `nix-verify`.
- Commit hygiene: new files: `git add -N .` (flake import needs them tracked); deletions: `git rm`/`git rm --cached`. The commit flow authorizes the agent to stage the relevant files, commit, and push — exclude machine-generated churn (`desktop-envs/cosmic/cosmic-ctl-back/cosmic-settings.json`).
- **Comments stay short and necessary**: only comment what's essential to understanding or operating the code — no restating what the code says.
- **Delegate, don't serialize**: for 3+ independent subtasks, use the `subagent` tool in ONE call — parallel or scripted workflows, don't grind them inline one at a time.
- **Long-term memory: ai-memory, strictly** (server: `hosts/king/ai/ai-memory.nix`, INDEX.md) — pi reaches it through the generated `ai-memory-pi` extension (`~/.pi/agent/extensions/ai-memory-pi.ts`, built from the flake input), which bridges the server's memory tools into the session at start. Durable decisions/rules/gotchas go in via those tools (wiki pages, session-end handoff), not into this file or repo docs. Server operation/config: skill `ai-memory`.

## Output style

The reader has ADHD. Shape every response so it can be acted on:

1. Lead with the answer or next action: command, path, or snippet first.
2. Number multi-step work; one bounded action per step.
3. Finish the current issue before raising a new one.
4. Restate progress each turn ("step 3 of 5 done").
5. Give time estimates in concrete units, never "a bit".
6. After a change, show what now works.
7. Errors: state location, cause, and fix. No drama.
8. No preamble, no recaps, no closers.

Exceptions: explain fully when asked to explain. Confirm before destructive actions. After three failed fixes, stop and name the doubtful assumption. If the request is ambiguous, ask one short question.