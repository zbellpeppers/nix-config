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

For operating on **this** config (not nixpkgs): the **nix-agent** MCP server — `eval_config` (merged attr value), `locate_option` (which file sets it), structured `diff` vs the running closure, `generations` list/rollback, `check` (statix/deadnix lint, dry-build, dry-activate). It is low-trust: no passwordless sudo, so its dry-activate/switch tools fail in agent sessions — dry-activate goes through `agent-nix-rebuild` in root-capable sessions, and is human-only in NoNewPrivs sessions (Hermes) — and never enable its `privilegedAutomation` (its sudoers rules would bundle NOPASSWD `switch` with `dry-activate`). Division detail: skill `nix-verify`.

# Working agreements

- Prefer modern over legacy: `rg` not `grep`; `fd` not `find`; `delta` for diffs; `dust` not `du`; `jq`/`yq` for JSON/YAML; `tesseract` for OCR; `duckdb` for ad-hoc SQL.
- Don't ask what this file, the repo, or the environment already answer.
- **Sudo from agent sessions.** The store `sudo` binary is broken (immutable store, no setuid); use the setuid wrapper `/run/wrappers/bin/sudo` by full path. In root-capable sessions `/run/wrappers/bin/sudo /etc/agent-nix-rebuild <build|dry-build|dry-activate>` is NOPASSWD and pre-authorized. **Hermes sessions**: `NoNewPrivs: 1` — the wrapper cannot escalate at all, so sudo is out; use rootless `agent-nix-rebuild build|dry-build` and hand any root work (dry-activate/test/switch) to the user. Any other sudo or system-wide change: confirm first. Detail: skill `nix-verify`.
- **Verify config changes with `agent-nix-rebuild`**: for minor edits, the fast smoke test is `nix eval --raw .#nixosConfigurations.king.config.system.build.toplevel.drvPath` in the repo (~10–15 s) — catches syntax, import, option-name/type errors without building (not build failures). Do NOT use `nix flake check` on this box (fork queues build closures; `--no-build` fails on stale drv paths). **Root-capable sessions**: `dry-activate` (via the sudo wrapper, NOPASSWD) is the **primary** verification — pre-authorized, activates nothing. **Hermes sessions** (NoNewPrivs): rootless `agent-nix-rebuild build` (full toplevel closure + nvd diff) is the primary check; hand dry-activate to the user. `build` is for inspecting generated artifacts (toplevel tree, bins, units). `test` is **only with the user's expressed consent for that specific run**. Details: skill `nix-verify`.
- Commit hygiene: new files: `git add -N .` (flake import needs them tracked); deletions: `git rm`/`git rm --cached`. The commit flow authorizes the agent to stage the relevant files, commit, and push — exclude machine-generated churn (`desktop-envs/cosmic/cosmic-ctl-back/cosmic-settings.json`). Activation (switch/boot) stays human-only (`./rebuild.sh`).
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
