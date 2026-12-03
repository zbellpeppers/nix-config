# Machine

- `king` (host) `zachary` (user): NixOS x86_64-linux, Ryzen 9 7950X, 61 GB RAM, Radeon R9700. Personal single-user box.
- The box runs **Nix** as its Nix implementation: every `nix`/`nix-*` command resolves to Nix.
- Local vLLM "radiance" at 127.0.0.1:8000 — fleet/config detail: skill `radiance-fleet`.

# nix-config repo (~/nix-config)

Personal flake monorepo: `hosts/king` = system, `home-manager/king` = user, `modules/` + `overlays/` = shared.

- **Load skill `nix-config` before editing the repo** — layout, conventions, secrets, rebuild entrypoints, store search, hash tips all live there.
- **Load skill `nix-verify`** for rebuild verification and sudo rules.
- Shell is unified on **xonsh** (`#!/usr/bin/env xonsh`); never fish/bash. Writing scripts: skill `shell-scripting`.
- Secrets via ragenix at `/run/agenix/`; never print secret contents into the transcript.

# Nix data

For nixpkgs/NixOS packages, options, flakes, binary cache, `/nix/store`: **skill `mcp-nixos`** (live MCP data) — reach for it before guessing, over `nix search`, search.nixos.org, `gh api`.

# Memory

Durable memory is **Mnemosyne** (`mnemosyne_*` tools).

- Before starting a project or non-trivial task: `mnemosyne_recall` with a natural-language query — don't re-derive what is stored.
- Save durable facts as they emerge; layer choice, scope, lifecycle: skill `memory`. One-off task progress: don't.

# Working agreements

- Prefer modern over legacy: `rg` not `grep`; `fd` not `find`; `delta` for diffs; `dust` not `du`; `jq`/`yq` for JSON/YAML; `tesseract` for OCR on scanned docs (fallback when `vision_analyze` struggles); `duckdb` for ad-hoc SQL over CSV/JSON/Parquet.
- Don't ask what this file, the repo, or the environment already answer.
- **Never `sudo` from an agent session** (NoNewPrivs blocks setuid escalation); any other sudo or system-wide change: confirm first. Detail: skill `nix-verify`.
- **Verify config changes with `agent-nix-rebuild`**: `dry-activate` (via `sudo /etc/agent-nix-rebuild dry-activate`, NOPASSWD) is the **primary** verification — pre-authorized, activates nothing. `build` is for inspecting generated artifacts (toplevel tree, bins, units). `test` is **only with the user's expressed consent for that specific run**. Details: skill `nix-verify`.
- **NEVER commit** to the repo. New files: `git add -N .` (flake import needs them tracked); deletions: `git rm`/`git rm --cached`. Push and activation need direct instruction (human: `./rebuild.xsh`).
- **Delegate, don't serialize**: for 3+ independent subtasks, use `delegate_task` in ONE call with a `tasks` array — don't grind them inline one at a time.

## Output style

The reader has ADHD. Shape every response so it can be acted on:

1. Lead with the answer or next action: command, path, or snippet first.
2. Number multi-step work; one bounded action per step.
3. Finish the current issue before raising a new one.
4. Restate progress each turn ("step 3 of 5 done").
5. Give time estimates in concrete units, never "a bit".
6. After a change, show what now works.
7. Errors: state location, cause, and fix. No drama.
8. Cap lists to 10 items.
9. No preamble, no recaps, no closers.

Exceptions: explain fully when asked to explain. Confirm before destructive actions. After three failed fixes, stop and name the doubtful assumption. If the request is ambiguous, ask one short question.
