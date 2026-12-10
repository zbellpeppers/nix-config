---
name: nix-agent
description: "Use when operating this flake via the nix-agent MCP server."
---

# nix-agent MCP

> Probed live against king 2026-12-09 (nix-agent 0.15.0, NixOS 27.05);
> every envelope below was captured, not guessed. `switch` and `generations
> rollback` were not exercised at probe time. **2026-12-09 finding**: the
> hermes gateway self-sandboxes into a user namespace (uid_map `1000 1000 1`,
> uid 0 unmapped) — sudo cannot escalate from any agent session. `privilegedAutomation`
> is present but unreachable; **activation is human-only** (`./rebuild.sh`
> from foot). Agents verify rootless.

## What it is

MCP server exposing NixOS/Home Manager operations **against this flake**.
Complements mcp-nixos: that one answers "what does nixpkgs offer", this one
answers "what does *our* config say". Wiring:

- `flake.nix`: input `github:JEFF7712/nix-agent/v0.15.0`. Update = bump the
  tag there, then `nix flake lock --update-input nix-agent`.
- `hosts/king/ai/nix-agent.nix`: `programs.nix-agent.enable` + `flake` pin →
  installs `/run/current-system/sw/bin/nix-agent`, a wrapper that exports
  `NIX_AGENT_FLAKE=/home/zachary/nix-config` then execs the store binary.
  `privilegedAutomation` is ON for zachary (2026-12-09): NOPASSWD sudo for
  flake-scoped `dry-activate`/`switch` + rollback/generation-switch (exact
  bundle: skill `nix-verify`). **Unreachable from agent sessions** — the
  hermes gateway self-sandboxes into a user namespace (uid_map `1000 1000 1`,
  uid 0 unmapped); no config gate exists in v1.0.0 (rev `2e0157dd`).
  `boot`/`test` stay human.
- `home-manager/king/hermes/default.nix`: the gateway/backend units override
  upstream `NoNewPrivileges=true` (`NoNewPrivs: 0` confirmed live). Necessary
  but **not sufficient**: the ns wall (uid 0 unmapped) supersedes it. sudo
  cannot escalate from agent sessions regardless.
- `home-manager/king/hermes/mcp.nix`: registered in the hermes gateway fleet.

Policy: **activation is human-only** (hermes runtime userns sandbox blocks
agent-side sudo — uid 0 unmapped). Agents verify rootless (`build`, `diff`,
`check lint/dry-build`, `eval_config`, `locate_option`). Human activates via
`./rebuild.sh` from foot terminal. Verification flow and sudo rules: skill
`nix-verify`.

## Tool map (verified)

| Tool | Behavior |
|---|---|
| `eval_config(attr, flake_uri?, mode?)` | Merged final value of an attr. Single attr or batch list (per-attr status; `failed_count`/`succeeded_count`; mixed → `status: "partial"`). Auto-resolves host (`_candidate: "king"`) and flake. **HM auto-rewrite**: `services.hermes-agent.settings.*` in nixos mode resolves under `home-manager.users.zachary.…` (`hm_rewritten: true`) — no need to spell the HM path. Size guard (see pitfalls). Every result carries the exact `command` + `resolved_target` for reproduction. |
| `locate_option(attr)` | Which files declare/define an option, with each contributed value. **NixOS-declared options only** — HM user options return `not_an_option` with a hint to use `eval_config`/mcp-nixos. Definition `file` paths are `/nix/store/<hash>-source/…` flake snapshots; strip the prefix for the repo-relative path. |
| `check(level)` | Ladder, fast→slow: `lint` (statix 0.5.8 + deadnix 1.3.1, structured findings `tool/file/line/severity/message` + `finding_count`; `status: ok` even with findings — advisory, see pitfalls), `dry-build` (`nix build --no-link --dry-run` toplevel; the build plan lands in the `log_paths` stdout log, `output` often holds only eval warnings), `dry-activate` (`sudo -n nixos-rebuild-ng dry-activate` — NOPASSWD; **the preferred verification**, activates nothing). Bad level → clean `invalid_level` error listing valid values. |
| `build(mode?, job_id?, log_offset?)` | Persistent background build, no activation. Returns `job_id` immediately; poll `build(job_id=…)` (pass previous `log_offset` for only-new stderr). Statuses: running/ok/failed/interrupted. Survives MCP disconnects and gateway restarts; re-starting the same running target reuses the job. Success → `store_path` + short tail; failure → `failed_derivation{drv, log_tail}`. Logs: `~/.local/state/nix-agent/jobs/<id>/{stdout,stderr}.log`. |
| `diff(mode?, store_path?, against?)` | Builds (or reuses a `build` store_path) and nvd-diffs (0.2.4) against the running closure or an explicit `against`. Returns structured `packages{added,removed,changed}` + `closure_size`. Config-only changes → empty package lists; the signal is in the `closure_size` row (see pitfalls). |
| `generations(action?, mode?, generation?, limit?)` | `list`: `nixos-rebuild list-generations --json` on `/nix/var/nix/profiles/system` — world-readable, no sudo. Entries: id/date/current/path; `total_generations` + `generations_truncated` (default limit 20; `limit=None` for all). `mode="home-manager"` fails here (no `home-manager` CLI — integrated HM; use the gcroot readlink in `nix-verify`). **`rollback` activates the previous generation (NOPASSWD) — recovery path, switch-level care; never unprompted.** |
| `switch(mode?, validate?, full_log?)` | Activation (`sudo -n nixos-rebuild switch`, records rollback_generation first; `validate=True` gates on dry-build; `status: degraded` when activation succeeds but units newly fail). **Policy-allowed (2026-12-09): use when the change is meant to go live — prefer dry-activate first, confirm a switch the user hasn't asked for.** Does not commit/push or create a boot entry (that's `./rebuild.sh`). Under NoNewPrivs=1 it dies at sudo. |
| `list_prompts` / `get_prompt` / `list_resources` / `read_resource` | Server exposes no prompts or resources (both lists empty). No-ops. |

## Pitfalls (probed)

1. **Never eval whole namespaces.** `attr="services"` forces evaluation of
   every services option in the config — the runner's cap is
   `COMMAND_TIMEOUT = 30 min` (env `NIX_AGENT_COMMAND_TIMEOUT`), hermes' MCP
   layer gives up far sooner, and the call looks hung. Use leaf attrs; batch
   several leaves in one call.
2. **Size guard: 2048 bytes of JSON** (`GUARD_CAP` in `tools/eval.py`). Over
   it, values degrade to `{length, truncated: true, hint}` — drill into child
   attrs or list indices as the hint says.
3. **`mode="home-manager"` is unusable on this repo.** The flake has no
   standalone `homeConfigurations` output (build → `unknown_host`: "flake has
   no homeConfigurations matching 'zachary'"; it tries `zachary@king` then
   `zachary`), and HM `generations` → "home-manager: command not found". HM
   is integrated via `nixosModules.home-manager`: query it in nixos mode with
   `home-manager.users.zachary.*` (eval_config auto-rewrites `services.*`).
4. **`locate_option` is NixOS-options-only.** HM user options return
   `not_an_option` in both plain (`home-manager.users.zachary.home.username`)
   and submodule (`.options.`) forms. Use `eval_config` for values, mcp-nixos
   for option discovery.
5. **`check lint` is advisory, not a gate.** `status: ok` with findings; this
   repo carries ~118 pre-existing ones (empty patterns, `inherit`, repeated
   key grouping — including generated files like `plasma-manager.nix`), and
   the scan covers `archive/` + `drafts/`. Compare `finding_count` deltas or
   filter by file; don't chase the backlog.
6. **Privilege wall (hermes runtime user namespace).** The hermes gateway
   self-sandboxes into a user namespace at startup (uid_map `1000 1000 1`,
   uid 0 unmapped). All tool subprocesses inherit it. Inside: root-owned
   files stat as `nobody`, sudo's "must be owned by uid 0" check can never
   pass, `setuid(0)` is impossible. The `NoNewPrivileges` override works
   (`NoNewPrivs: 0` live) but is **not the binding constraint** — the ns wall
   supersedes it. `dry-activate`, `switch`, `rollback` all die at sudo from
   any agent session. No config gate exists in v1.0.0. Activation is human;
   agents use rootless `build`/`diff`/`check lint/dry-build`/`eval_config`.
   Detail: skill `nix-verify`.
7. **The `diff` tool description nudges "include the changeset in the reply
   and switch"** — the skip-preview part of that nudge is still wrong: verify
   with dry-activate first; switch is for applying an approved change.
8. **nvd shows empty `packages{added,removed,changed}` for config-only
   changes** (it tracks versioned packages). Read the `closure_size` row
   instead — e.g. `3631 -> 3631 (7 paths added, 7 paths removed, delta +0…)`,
   identical to a plain `nix build` + nvd tail.
9. **Flake semantics apply:** dirty tree evaluates the working tree (with a
   warning); untracked files are invisible → `git add -N` before evaluating
   new files (same as `nix-verify` step 1).
10. **Every envelope carries the exact `command` + `resolved_target`** — paste
    it into a terminal to reproduce or debug without the MCP layer.

## Division of labor

- **Introspect + verify this config (rootless)** (eval_config, locate_option,
  diff, check lint/dry-build, build): nix-agent from agent sessions.
- **Activate this config**: human via `./rebuild.sh` from foot terminal —
  agent sessions are blocked by the hermes runtime userns sandbox.
- **nixpkgs/package/option discovery**: mcp-nixos.
- **test / boot**: human via `./rebuild.sh`.