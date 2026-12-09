---
name: nix-agent
description: "Operate on this machine's NixOS config with the nix-agent MCP tools (build, diff, eval_config, locate_option, check, generations, switch). Use when building, diffing, diagnosing a failed build, rolling back a generation, or asking what the live config currently resolves to. Trigger signals: 'nix-agent', 'dry-build', 'dry-activate', 'rollback', 'unknown_host', 'target_locked', 'privilege' from switch, 'what does the config resolve to'. Verification policy and sudo rules: skill nix-verify."
---

# nix-agent

Seven MCP tools; none of them edit files. They build, diff, evaluate,
locate, check, and manage generations of the **real** config at
`/home/zachary/nix-config` (host `king`). Division of labor:

- **Native file tools** edit `.nix` files.
- **mcp-nixos** discovers packages/options (what exists, what it means).
- **nix-agent** operates on this machine's actual config (what it resolves
  to, whether it builds, what a change would do).
- **nix-verify** owns verification policy and sudo details.

Every result is a compact JSON envelope. Read the envelope — it already
holds what you would re-fetch by hand (see Envelope discipline).

## Privilege boundary on king (verified 2026-12-09)

`programs.nix-agent` is enabled with the flake pinned to
`/home/zachary/nix-config` (`hosts/king/ai/nix-agent.nix`). There is **no**
privilegedAutomation: the only NOPASSWD sudoers rule on this box is
`shutdown`.

- Callable and unrestricted: `build`, `diff`, `eval_config`,
  `locate_option`, `check("lint")`, `check("dry-build")`,
  `generations(action="list")`.
- Sudo-gated (`sudo -n`): `switch`, `check("dry-activate")`,
  `generations(action="rollback")`. They fail with a `privilege`
  diagnosis (`sudo: a password is required`). **Do not attempt them; do
  not suggest workarounds.** Activation is human-only: the user runs
  `./rebuild.sh`. `generations list` still works for inspecting history.
- AGENTS.md may still claim "agents may activate" — that text is stale
  (predates the 2026-12-09 hermes-retirement commit that removed the
  NOPASSWD bundle). The module file and live sudoers are authoritative.

## Tool surface

- `build(job_id?, log_offset?)`: persistent background build, no
  activation. Returns `job_id`; poll with the previous `log_offset` for
  new lines. `running` = keep polling; `ok` carries `store_path`; failure
  carries `failed_derivation{drv, log_tail}`. Jobs survive MCP
  disconnects; restarting the same target reuses the running job.
  `interrupted` = worker exited without a result, not proof the daemon
  work was cancelled.
- `diff(store_path?, against?)`: package adds/removes/version bumps vs
  the running closure (nvd, fallback diff-closures). Reuse a `store_path`
  from `build()`. Include the changeset in the reply. An empty package
  list means no *package* changes — different closure paths can still
  carry changed config; don't call that "no change".
- `eval_config(attr)`: final merged value after all modules/overlays.
  Pass a **list** to batch. Attrs are relative to the host config
  (`services.x`); leading `config.` is stripped. In NixOS mode a missing
  attr retries as `home-manager.users.zachary.<attr>` (`hm_rewritten`).
  Statuses: `ok` / `partial` / `failed` with `succeeded_count`,
  `failed_count`, `first_error`. Values >~2 KB degrade to a head slice
  (`truncated: true`) — eval a narrower leaf, don't retry.
- `locate_option(attr)`: which files set an option (`declarations` +
  `definitions`). Use instead of grepping the tree. Plain config values
  return `not_an_option` — use `eval_config` there.
- `check(level)`: `"lint"` (statix + deadnix, structured `findings`),
  `"dry-build"` (eval + build plan), `"dry-activate"` (sudo-gated here —
  see above).
- `generations(action, generation?, limit?)`: list (default 20, keeps
  `current`; `limit=None` for all; entries carry `path`) or rollback
  (sudo-gated here).
- `switch`: sudo-gated here — see above. If it ever runs, it records
  `rollback_generation`, returns `summary` (units, derivations, package
  delta, `health`, `warnings`), and `status: "degraded"` means units
  newly failed.

## Mode: always `mode="nixos"`

Home Manager is integrated on king (wired via
`home-manager.nixosModules.home-manager` in `hosts/default.nix`; no
standalone `~/.config/home-manager` flake exists). Never use
`mode="home-manager"` — there is no standalone HM target. Spell HM attrs
`home-manager.users.zachary.<attr>` under `mode="nixos"` (the default;
the tool retries that spelling if you pass the bare attr).

## Workflow

1. Discover: `eval_config` for what the config resolves to now;
   `locate_option` for which file to open.
2. Edit `.nix` files. New files: `git add -N` first — the flake imports
   a git snapshot and untracked files are invisible.
3. `check("lint")` — fix findings worth fixing.
4. `check("dry-build")` — catches eval/build errors cheaply.
5. `diff()` — report the changeset in the reply.
6. **Stop.** Activation is the user's: hand off with the `diff()`
   summary and point at `./rebuild.sh`. Never `switch` yourself.

For trivial edits, steps 3–5 are judgment calls; the eval smoke test
(`nix eval --raw .#nixosConfigurations.king.config.system.build.toplevel.drvPath`)
is the cheapest "does it eval" check. Detail and pitfalls: skill
nix-verify (includes why `nix flake check` is banned on this box).

## Failure triage

Read three fields in order, then stop: `first_error` → `error_detail`
(`{message, file, line, column}` — a direct edit target) →
`failed_derivation.log_tail` (already fetched). Do **not** re-run
`nix log` or request `full_log=True` unless these are absent.
`unknown_host` / `target_locked` / `unknown_generation` are early exits —
no command ran; the server is flake-pinned, so a missing host attr means
pass an explicit `flake_uri` like `/home/zachary/nix-config#king`, not a
retry.

## Envelope discipline

- Byte accounting (`raw_bytes`/`returned_bytes`) lives in the usage log
  (`nix-agent usage`), never in the MCP response.
- Keep `job_id`s across polls; pass back each poll's `log_offset`.
- Batch attr checks: `eval_config([...])` answers N questions in one call.
- `full_log=True` and raw `output` are last resorts for when the trimmed
  view genuinely lacks what you need.