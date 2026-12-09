---
name: nix-verify
description: "Use when verifying or activating nix-config changes."
---

# nix-verify

Verify nix-config changes with agent rebuilds; know which rebuild paths exist and which need sudo.

> Provenance: adapted 2026-12-08 from the pi copy (`home-manager/king/pi/skills/nix/nix-verify/SKILL.md`, archived then — pi retired 2026-12-08, revived 2026-12-09). Rewritten 2026-12-09 for the activation policy change; same-day finding: the hermes gateway self-sandboxes into a user namespace (uid_map `1000 1000 1`, uid 0 unmapped) that blocks all agent-side sudo — activation is human-only. `agent-nix-rebuild` is removed. Facts verified against the live Hermes session.

## When to Use

- After editing the nix-config flake (hosts/king, home-manager/king, modules/, overlays/), before calling the change done.
- Before activating (switch) a change, or rolling a generation back.
- When it is unclear why sudo fails — or must not be used — in an agent session.

## Session capability check (first step)

`grep NoNewPrivs /proc/self/status` — the override makes this `0` (confirmed live 2026-12-09), but **NoNewPrivs is no longer the binding constraint**. The hermes gateway self-sandboxes into a user namespace at startup (uid_map `1000 1000 1`, uid 0 unmapped); all tool subprocesses inherit it. Inside: root-owned files stat as `nobody`, sudo's uid-0 check can never pass, setuid(0) is impossible. No sudoers rule or NoNewPrivileges override crosses this boundary. **Agent sessions cannot sudo at all** — use rootless `build`/`diff`/`eval_config`/`locate_option` and hand activation to the user. The human foot terminal (init ns, uid_map full) has working sudo.

## The NOPASSWD bundle (privilegedAutomation, enabled 2026-12-09 — present but unreachable from agent sessions)

`hosts/king/ai/nix-agent.nix` → `programs.nix-agent.privilegedAutomation` renders exactly these sudoers rules for zachary (upstream nix-agent module). **Currently unreachable from agent sessions** (hermes runtime userns sandbox, uid 0 unmapped); the rules work from the human foot terminal (init ns):

- `nixos-rebuild dry-activate --flake /home/zachary/nix-config*` — **the preferred verification**
- `nixos-rebuild switch --flake /home/zachary/nix-config*` — apply
- `nixos-rebuild switch --rollback`
- `nix-env -p /nix/var/nix/profiles/system --switch-generation *`
- `/nix/var/nix/profiles/system/bin/switch-to-configuration switch`

The rollback/generation-switch rows ship with the option (upstream intends the broader bundle on trusted local machines) — treat them with switch-level care. **`boot` and `test` are NOT in the bundle** — they stay human (`./rebuild.sh`). The rules pin `${pkgs.nixos-rebuild}`'s store path and nix-agent resolves the same path at runtime; both re-render together at every rebuild, so a nixpkgs bump cannot desync them — a mismatch would surface as a `privilege` diagnosis from nix-agent's tools.

## Rebuild modes — what each is for

| Command | Run as | Purpose |
|---|---|---|
| nix-agent `check(level='dry-activate')` | sudo (NOPASSWD) | **Human-only from agent sessions** (hermes runtime userns blocks sudo). From foot terminal: full eval + build + the dry-activate phase of switch-to-configuration: shows exactly what would change, activates nothing, leaves /etc/nixos untouched. |
| nix-agent `diff` | rootless | Structured nvd package diff vs the running closure — the package-level counterpart. A large removed list or shrinking closure size means investigate before calling it done. |
| nix-agent `build` | rootless | Full toplevel closure build as a persistent background job; inspect artifacts via the envelope's `store_path`. |
| nix-agent `switch` | sudo (NOPASSWD) | **Human-only from agent sessions** (hermes runtime userns blocks sudo). From foot terminal: apply the config. Records rollback_generation first; `validate=True` gates on dry-build; `status: degraded` when activation succeeds but units newly fail. Does NOT commit/push and creates NO boot entry (unlike `./rebuild.sh`). |
| nix-agent `generations(action='rollback')` | sudo (NOPASSWD bundle) | **Human-only from agent sessions.** Activate the previous generation (or a given one) — recovery path, same care as switch; never unprompted. |
| `./rebuild.sh` (nrs/nrt/nrb) | human | **THE activation path.** `test`/`boot` + the commit/push flow. **This host has no VM: `test` does a FULL SWITCH on the live system but creates NO boot entry** — only with the user's expressed consent for that specific run. |

## Verifying a change (default flow)

0. For minor edits (option values, comments, small module tweaks), start with the fast eval smoke test (~10–15 s, pure eval): `nix eval --raw .#nixosConfigurations.king.config.system.build.toplevel.drvPath` in ~/nix-config. It forces full evaluation — syntax, imports, option names/types, module merge — and catches eval-time errors without building. It does NOT catch build-time failures (compile/link errors like shed's rusqlite -lsqlite3). Do NOT use `nix flake check` on this box: plain check queues build closures (observed 67 GiB fetch plan), and `--no-build` still fails misleadingly ("path ... is not valid") because this fork's derivationStrict validates embedded store paths against the store. There is deliberately no `checks` output in the flake for this reason.
1. If you created new files (or new dirs whose files the flake imports), run `git add -N .` first — the flake imports via a git snapshot and untracked/new files are invisible (imports fail with "does not exist in Git repository"). Modified tracked files are visible in a dirty tree.
2. **Rootless verification**: nix-agent `check(level='dry-build')` + `build` + `diff` — a clean build (no errors, sensible closure delta) is the definition of done for agent-side verification. `dry-activate` and `switch` are runtime-blocked from agent sessions (hermes userns); hand activation to the user. A large removed list or shrinking closure means investigate before calling it done.
3. Use nix-agent `build` when you need to INSPECT what was generated: the envelope's `store_path` points at the toplevel. Units live under `<toplevel>/systemd/` in this layout (not `nixosUnits/`); `fd -H 'pattern' <store_path>` finds the artifacts (unit files, etc/ entries, bins). Zero hits where a change should land = the change is not in effect.
4. **Activation is human**: hand the change to the user for `./rebuild.sh` from foot terminal. Agent sessions cannot sudo (hermes runtime userns sandbox, uid 0 unmapped). After the user activates, verify via `generations(action='list')` (rootless, world-readable) or ask them to check unit health.
5. Commits/pushes follow the commit flow, which the agent may execute in its normal session — machine-generated churn stays excluded. Note `switch` via nix-agent does NOT commit/push (that's `./rebuild.sh`'s behavior).

## Sudo quirks

- **Agent sessions cannot sudo — period.** The hermes gateway self-sandboxes into a user namespace at startup (uid_map `1000 1000 1`, uid 0 unmapped). All tool subprocesses (nix-agent MCP server, terminal tools) inherit it. Inside: root-owned files stat as `nobody` (65534), sudo's "must be owned by uid 0 and have the setuid bit set" check can never pass, `setuid(0)` is impossible. No sudoers rule, NoNewPrivileges override, or PATH fix crosses this boundary.
- The wrapper `/run/wrappers/bin/sudo` is `root:root 4511` on a non-nosuid tmpfs (`/run/wrappers` is a separate mount from `/run`) — ownership and mount are fine (proven from the human foot terminal). The earlier diagnosis "wrapper ownership/mount needs fixing" was **wrong**; the wall is the runtime namespace, not the filesystem.
- The `NoNewPrivileges` override on the hermes units works (`NoNewPrivs: 0` confirmed live 2026-12-09) but is **not the binding constraint** — the ns wall supersedes it. `NoNewPrivs: 1` would be a second, independent blocker; it is not present.
- nix-agent's privileged tools (`dry-activate`, `switch`, `rollback`) invoke bare `sudo`; even with perfect PATH resolution they die at the uid-0 check inside the ns. The `mcp.nix` PATH wrap (prepend `/run/wrappers/bin`) is moot.
- **Human foot terminal** (init ns, uid_map `0 4294967295 4294967295`): sudo works. `./rebuild.sh` is the activation path. Store `sudo` is independently unusable (immutable store, no setuid) but that's moot from the human terminal which uses the wrapper.

## Pitfalls

- When a nix command seems to hang, don't wait it out or raise the timeout — re-run with a short timeout (~60 s) and inspect what it's planning: `nix build --print-out-paths .#<attr> 2>&1 | rg -v 'copying path'` shows the queued derivations and the fetch list ("these N paths will be fetched"). `nix derivation show <drv> | jq` proves whether the target drv itself is trivial. That split found `nix flake check` queueing a 67 GiB closure for a one-line check.
- `nix path-info <file.drv>` returns the drv path, not its outputs. Read the `Derive([("out","/nix/store/...` line at the top of the drv file to get the output path.
- **`nix eval` takes exactly ONE positional attr path** — a second `.#...` attr fails with `error: unexpected argument`. Evaluate attrs one at a time, or bundle with `nix eval --json --impure --expr 'let f = builtins.getFlake "/home/zachary/nix-config"; in { a = f.nixosConfigurations.king.config.<attr>.<leaf1>; b = ...; }'`.
- **Never `nix build` a bare .drv file**: `nix build /nix/store/<name>.drv` fails "don't know how to build these paths … there is no substituter that can build it" (and `--rebuild 0` parses `0` as a path argument). Build through a flake reference instead — or just run nix-agent dry-activate / `build`, which realize the whole closure; afterward `cat` the rendered outputs directly. To find a rendered config file: `nix eval --raw .#nixosConfigurations.king.config.systemd.services.<svc>.serviceConfig.ExecStart | grep -o '/nix/store/[^"]*<file-suffix>'`. The `--impure --expr` getFlake route around ExecStart hits string-context errors ("expected a list but found a string with context", `unsafeDiscardStringContext` failures) — the plain flake-attr eval + grep is the reliable form.
- `builtins.getFlake` (with `--impure --expr`): `.inputs.<name>.outPath` and `.sourceInfo` work (verified nix 2.35.6, 2026-12-08); `.name` still fails. To find the current system's nixpkgs source: `nix path-info -rS /run/current-system | grep -oE '/nix/store/[a-z0-9]+-source'`.
- Store path lookup by name: `fd -H 'pattern' /nix/store` (sub-second to ~9s, always current). plocate is not in the config. Never `find /nix/store` — the tree is huge and the scan hangs until the user aborts.
- `rg -r` is `--replace`, not recursive (recursion and line numbers are already defaults): `rg -rn pattern` silently rewrites every match to `n`, corrupting the evidence you are about to trust. Use plain `rg` or `rg -n`.
- **`nix-locate` DB is prebuilt — use it, don't build locally.** The DB comes from the **nix-index-database** flake input (weekly upstream; NixOS module in `hosts/default.nix` overrides `programs.nix-index.package` with a wrapper pointing at the prebuilt store DB). A *local* `nix-index` DB build fails on this box in its package-query step (`nix-env … attribute 'coqPackages' not found` — a deprecated-alias eval break; the identical nix-env command succeeds standalone, cause unresolved — Nix-fork quirk when nix-env runs as a grandchild of the nix-index binary). Coverage caveat: the prebuilt DB indexes nixpkgs packages — self-maintained/overlay packages (shed, opnsense-mcp-server) are absent; use `fd -H 'pattern' /nix/store` for those. Refresh: `nix flake update nix-index-database`.
- **Store `bin/` executables are bash wrapper scripts that rewrite PATH**, prepending their own dependency store paths — so a `PATH=/shim:$PATH` prefix does NOT intercept the nested tools they spawn (`command -v` inside the wrapper still resolves the store copy). To debug what a store binary actually invokes, `head` the wrapper script or shim by editing the wrapper, not PATH.
- `nix search nixpkgs <attr>` on this box dumps pages of "evaluating legacyPackages…" noise. Use `nix eval --raw nixpkgs#<attr>.version` (or `nix eval nixpkgs#<attr>` + grep) for targeted answers; it's also the fastest way to prove a package is/isn't in pinned nixpkgs (`error: flake … does not provide attribute` = absent; `error: X has been replaced with Y` = renamed).
- `nix eval --raw` is unreliable for list/attrset options (`environment.shells`, `environment.systemPackages`) — it can come back empty. Use `nix eval --json ~/nix-config#nixosConfigurations.king.config.<attr> | jq -r '.[]'` to confirm a package or shell actually landed, and inspect rendered /etc files in the built toplevel (see step 3).
- The closure diff (nvd) needs no sudo — /nix/var/nix/db is world-readable, so run it as yourself. `nvd diff -s` narrows output to direct deps. dry-build realizes nothing, so it never prints a diff.
- **nix-agent `build` builds HM derivations but materializes no `$HOME` files.** HM is wired via `nixosModules.home-manager`, so after `build` the HM generation and its rendered artifacts ARE in the store and inspectable (e.g. hermes `hermes-config.yaml` — it is JSON; inspect with `jq`). Only the landing of files in `$HOME` (home.file targets, the live `~/.hermes/config.yaml`) waits for an activation. When picking a rendered generation: stale ones accumulate in the store — select by content signature (`jq -e 'has("<new-key>")' <path>`), never by `fd` order or mtime (store files carry epoch mtimes — `ls -t` ranks noise); the drv file's `Derive([("out",...)])` header line gives the exact output path.
- **Evaluating home-manager user options**: `nixosConfigurations.king.config.home-manager.users.<name>` exposes the merged user config directly — there is NO `.config` level under the user (`...users.zachary.config.<opt>` fails with "does not provide attribute"); probe the shape with `--apply 'builtins.attrNames'` before digging. To serialize an attrset option: `nix eval --raw <attr> --apply 'builtins.toJSON'` — without `--raw` the JSON prints as an escaped string, and plain `--json` fails outright when the attrset contains functions ("cannot convert a function to JSON").
- **`home.file` keys are paths relative to `$HOME` — the leading dot matters.** `home.file."config/foo"` lands in `~/config/foo` (no dot), and the app silently runs on defaults (real case: dropshade config wired without the dot → app ignored it, user reported "not using those settings"). When an app "ignores" its home-manager-managed config, check BOTH `~/.config/<app>` and `~/config/<app>` before suspecting file *syntax*.
- **Finding the ACTIVE home-manager generation**: the standard locations don't exist on king (`~/.local/state/nix/profiles/home-manager` and `/nix/var/nix/profiles/per-user/` are absent). Use `readlink ~/.local/state/home-manager/gcroots/current-home` → the active `*-home-manager-generation` store path; inspect its `home-files/` tree (actual activated file layout), `activate` script, and `gen-version`. Newest-by-mtime `/nix/store/*home-manager-generation` is NOT necessarily the active one — don't rank store paths by `ls -dt`; follow the gcroot link.