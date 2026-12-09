# Machine

- `king` (host) `zachary` (user): NixOS x86_64-linux, Ryzen 9 7950X, 61 GB RAM, Radeon R9700. Personal single-user box.
- The box runs **Nix** as its Nix implementation: every `nix`/`nix-*` command resolves to Nix.
- Local vLLM "radiance" at 127.0.0.1:8000 — fleet/config detail: skill `radiance-fleet`.

# nix-config repo (~/nix-config)

Personal flake monorepo: `hosts/king` = system, `home-manager/king` = user, `modules/` + `overlays/` = shared.

- **Repo map: `INDEX.md`** — one line per host/module/home-manager file (what it configures, where). Read it before exploring the tree to find "where does X live"; it beats grep-scanning. Maintenance is owned by the self-review pass.
- **Load skill `nix-config` before editing the repo** — layout, conventions, secrets, rebuild entrypoints, store search, hash tips all live there.
- **Load skill `nix-verify`** for rebuild verification and sudo rules.
- The unified shell is **shed** — both users' login shells and all repo scripting (`#!/usr/bin/env shed`). (shed config: `home-manager/common/configs/shed/default.nix`; archived skill: `archive/pi/home-manager/king/pi/skills/code/shell-scripting`.)
- Secrets via ragenix at `/run/agenix/`; never print secret contents into the transcript.

# Nix data

For nixpkgs/NixOS packages, options, flakes, binary cache, `/nix/store`: **skill `mcp-nixos`** (live MCP data) — reach for it before guessing, over `nix search`, search.nixos.org, `gh api`.

For operating on **this** config (not nixpkgs): the **nix-agent** MCP server — `eval_config` (merged attr value), `locate_option` (which file sets it), structured `diff` vs the running closure, `generations` list/rollback, `check` (statix/deadnix lint, dry-build, dry-activate), `build`, `switch`. **Policy (revised 2026-12-09): activation is human-only.** The `agent-nix-rebuild` wrapper and nix-agent's `privilegedAutomation` bundle were removed as unnecessary — no NOPASSWD sudo rule exists for config operations (only `shutdown`), so nix-agent's sudo-gated tools (`switch`, `check dry-activate`, `generations rollback`) fail in agent sessions. Agents verify rootless (`build`, `diff`, `check dry-build`, `eval_config`); activation/test/boot stay human (`./rebuild.sh`). Tool surface: skill `nix-agent`; policy + sudo detail: skill `nix-verify`.

# Working agreements

- Prefer modern over legacy: `rg` not `grep`; `fd` not `find`; `delta` for diffs; `dust` not `du`; `jq`/`yq` for JSON/YAML; `tesseract` for OCR; `duckdb` for ad-hoc SQL.
- Don't ask what this file, the repo, or the environment already answer.
- **Sudo from agent sessions.** The store `sudo` binary is broken (immutable store, no setuid); use the setuid wrapper `/run/wrappers/bin/sudo` by full path. The only NOPASSWD rule is `shutdown` — there is no passwordless path for config operations (the agent-nix-rebuild wrapper and nix-agent's `privilegedAutomation` were removed 2026-12). Activation is human-only: verify rootless, hand off to `./rebuild.sh`. Any other sudo or system-wide change: confirm first. Detail: skill `nix-verify`.
- **Verify config changes with nix-agent**: for minor edits, the fast smoke test is `nix eval --raw .#nixosConfigurations.king.config.system.build.toplevel.drvPath` in the repo (~10–15 s) — catches syntax, import, option-name/type errors without building (not build failures). Do NOT use `nix flake check` on this box (fork queues build closures; `--no-build` fails on stale drv paths). **Primary verification = nix-agent `check(level='dry-build')` + `diff()`** — rootless, activates nothing, shows what would change. `build` is for inspecting generated artifacts (toplevel tree, bins, units). `switch`/`dry-activate`/rollback are sudo-gated with no NOPASSWD rule — they fail in agent sessions; activation is handed to the user (`./rebuild.sh`; `test`/`boot` human-only there). Details: skill `nix-verify`.
- Commit hygiene: new files: `git add -N .` (flake import needs them tracked); deletions: `git rm`/`git rm --cached`. The commit flow authorizes the agent to stage the relevant files, commit, and push — exclude machine-generated churn (`desktop-envs/cosmic/cosmic-ctl-back/cosmic-settings.json`). Activation: human-only (`./rebuild.sh`); agents verify rootless (skill `nix-verify`).
- **Comments stay short and necessary**: only comment what's essential to understanding or operating the code — no restating what the code says.
- **Delegate, don't serialize**: for 3+ independent subtasks, use the `delegate_task` tool in ONE call — parallel or scripted workflows, don't grind them inline one at a time.
- **Long-term memory: ai-memory, strictly** (server: `ai/ai-memory.nix`, skill: `memory`, INDEX.md) — built-in hermes memory is disabled; never suggest or rely on USER.md/MEMORY.md. **Load skill `memory` before performing any task** — it is the entry point for all memory work (scope rule, tool map, hooks). `memory_query` before designs or "why is X like this" questions; durable decisions/rules/gotchas go in via its tools (wiki pages, `memory_handoff_begin` at session end), not into this file or repo docs.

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
