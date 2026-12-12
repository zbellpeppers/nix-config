---
name: nix-rebuild
description: "Use when rebuilding, activating, or rolling back this NixOS config from an agent session — applying changes, previewing activation, diffing generations, recovering from a bad apply — or when verifying nix-config changes rootless and answering sudo/activation questions. Runs through the nix-agent MCP server. Trigger signals: 'rebuild', 'apply the config', 'activate', 'nix-agent', 'nixos-rebuild', 'dry-activate', 'nvd diff', 'rollback', 'generations', 'degraded', 'build job', 'what would change', 'verify the change', 'does it build', 'statix', 'deadnix', 'sudo fails', 'NOPASSWD', 'passwordless', 'how do I apply this'."
---

# nix-rebuild

Rebuild and verify this config through the **nix-agent MCP server**
(JEFF7712/nix-agent): tools `check`, `build`, `diff`, `switch`,
`generations`, `eval_config`, `locate_option` (exposed as
`mcp__nix_agent__*`). Policy (user decision 2026-12-12): agents verify
AND apply through nix-agent — `switch`/rollback are agent-callable via
its `privilegedAutomation`; `./rebuild.sh` remains the human entrypoint.
(The old `agent-rebuild.sh` + wrapper were removed 2026-12-12.)

Use it after editing the flake (hosts/king, home-manager/king, modules/,
overlays/) — before calling a change done — and whenever a
sudo/activation question comes up. Confirm any other system-wide change
before proposing it.

## Expected wiring on king

- Flake input `nix-agent` + `nix-agent.nixosModules.default` +
  `programs.nix-agent.enable`, `flake = /home/zachary/nix-config`,
  `privilegedAutomation` for user `zachary`.
- **`mode` is always `"nixos"`** — home-manager is integrated as a NixOS
  module (single system closure; there is no standalone HM flake). Never
  pass `mode="home-manager"`.
- Target auto-resolves (`$NIX_AGENT_FLAKE` pin → host `king`); explicit
  `flake_uri` is optional. Privileged ops reject remote refs and other
  checkouts (`target_locked`).
- If `mcp__nix_agent__*` tools are not registered, the server was down at
  pi session start (tools register once, at session start) or wiring is
  incomplete — restart pi, or use the shell fallbacks below.

## The flow

1. **Eval smoke first** (shell, rootless, ~10–15 s):
   `nix eval --raw .#nixosConfigurations.king.config.system.build.toplevel.drvPath`
   — forces full evaluation (syntax, imports, option names/types, module
   merge); catches eval-time errors without building. It does NOT catch
   build-time failures. New files need `git add -N` first (flake imports
   a git snapshot — untracked files are invisible, imports fail with
   "does not exist in Git repository"). Never `nix flake check` on this
   box: plain check queues build closures (observed 67 GiB fetch plan),
   and `--no-build` still fails misleadingly — this fork's
   derivationStrict validates embedded store paths; the flake
   deliberately has no `checks` output for this reason.
2. **`check(level="lint")`** — statix + deadnix findings, structured.
   A linter exiting non-zero just means findings exist: status stays
   `ok` with a `findings` list. Fast; run it before any build.
3. **`build`** — background job: returns `job_id` promptly; poll
   `build(job_id=...)` for incremental log tails (`log_offset`) and the
   final result. Success carries `store_path`; failure carries
   `failed_derivation {drv, log_tail}`. Repeated starts for the same
   running target return the existing job. 30-min default timeout
   (`NIX_AGENT_COMMAND_TIMEOUT` to override). This is the long step —
   poll, don't block the session on anything else.
4. **`diff`** — structured changeset vs the running closure:
   `packages: {added, removed, changed: {name, old, new}}` +
   `closure_size`; pass the `store_path` from build to reuse it. Raw
   nvd-style text only when the diff doesn't parse. A large removed list
   or shrinking closure: investigate before applying.
5. **`switch(validate=True)`** — the apply. `validate=True` gates on a
   successful dry build **in code** before activating; use it unless you
   just built and diffed in the same breath. Records
   `rollback_generation`. Returns a `summary` (units changed, derivations
   built, package changes vs the rollback generation) and a `health`
   object (systemd units newly failed / resolved / still failing after
   activation). **`status: "degraded"`** = new units failed → the reply
   carries a rollback hint; act on it. Run it after `build` completed so
   activation is fast — `switch` is synchronous (it can't be a job).
6. **Bad apply?** `generations(action="rollback", generation=<the
   rollback_generation>)` — any retained generation, not just the
   previous one. `generations(action="list")` to browse (newest first,
   `current` always preserved; pass `limit=None` for all). An id that
   matches nothing returns `unknown_generation` and runs nothing.

`check(level="dry-activate")` = activation preview (units restarted,
etc.) without switching — same command the old script ran.
`check(level="dry-build")` = full closure build without activation
(what `build` does, synchronous).

## Introspection tools

- **`eval_config(attr)`** — merged final value of any config attribute
  (all modules/overlays applied). Takes `config.` /
  `nixosConfigurations.king.config.` prefixes; retries missing attrs
  under `home-manager.users.<user>.…` (`hm_rewritten: true`). Values
  above ~2 KB degrade to names/length/head slice with `truncated: true`
  + a hint. **Batching (list of attrs) works** — retested 2026-12-12
  under pi (3/3 attrs resolved, `succeeded_count`/`failed_count`
  reported); the v0.15.0-era breakage was environmental (server PATH).
  One attr per call is still fine when a single value is all you need.
- **`locate_option(attr)`** — which files set an option: `declarations`
  (where it's born) + `definitions` (`{file, value}` per setting file,
  values scrubbed: derivations → store path, depth-capped). `not_an_option`
  status + hint for plain config values (use `eval_config`) or package/
  option discovery (use mcp-nixos).

## Known nix-agent quirks on this box

- **Privileged argv form**: nix-agent runs `sudo -n` (bare, PATH-resolved)
  with the **resolved store path** of `nixos-rebuild` — e.g.
  `sudo -n /nix/store/…-nixos-rebuild/bin/nixos-rebuild switch --flake
  /home/zachary/nix-config*`. A missing NOPASSWD rule fails immediately
  with a `privilege` diagnosis (never hangs).
- **Bare `sudo` resolves wrong here**: the store `sudo` is broken on this
  immutable box (no setuid); only `/run/wrappers/bin/sudo` works. If the
  MCP server's environment resolves `sudo` to the store binary,
  privileged ops die with "sudo must be owned by uid 0" — the fix belongs
  in the server's PATH/wrapper, not in retrying. Symptom is distinct from
  an auth failure ("a password is required" = rules not live/argv mismatch).
- **`build` spawns bare `nix`** — if it returns instantly with
  "nix: command not found", the server environment lacks nix on PATH
  (observed under hermes, Dec 2026). Under pi this is fixed by the MCP
  entry's env pin (`PATH=/run/wrappers/bin:/run/current-system/sw/bin`,
  `home-manager/king/pi/mcp.nix`) — verified 2026-12-12: build ran clean.
  If the symptom ever returns, fix the server env, don't retry; shell
  fallback: `nix build --no-link .#nixosConfigurations.king.config.system.build.toplevel`
  (verify the TRUE exit code — a `| tail` pipeline masks it).
- **fastmcp deps**: the flake's own package is self-contained (pins its own
  nixpkgs) — verified 2026-12-12: builds clean, server completes an MCP
  `initialize` handshake. nixpkgs' `fastmcp` is broken against mcp 2.x, but
  that only matters if you repackage nix-agent against nixpkgs (the old
  hermes-era self-maintained integration needed a `fastmcp-slim` shim).
- **No mutex**: nix-agent has no rebuild lock (its `target_locked` is a
  pin guard, not a concurrency control). A human `./rebuild.sh` or a
  second agent switching concurrently races the profile swap — check
  `pgrep -f nixos-rebuild` if something looks wedged.

## Privilege + sudo quirks

Privileges come from **`programs.nix-agent`'s own rendered sudoers rules**
(`hosts/king/ai/default.nix`: `enable = true`, `flake =
/home/zachary/nix-config`, `privilegedAutomation` for `zachary`). The
module renders NOPASSWD rules pinned to resolved store paths — verified
live in `/run/current-system/etc/sudoers` 2026-12-12: `nixos-rebuild
switch --flake /home/zachary/nix-config*`, `nixos-rebuild dry-activate
--flake …`, `--rollback`, plus the generation-swap helpers (`nix-env -p
/nix/var/nix/profiles/system --switch-generation *`,
`switch-to-configuration switch`). No hand-written wrapper or ruleset —
the old `agent-rebuild.nix`/`agent-rebuild-priv` pair was removed
2026-12-12.

- **sudo = the setuid wrapper `/run/wrappers/bin/sudo`** (mode 4511). The
  immutable store cannot permit setuid, so the store `sudo`
  (`/run/current-system/sw/bin/sudo`) errors "sudo must be owned by uid 0
  and have the setuid bit set". nix-agent runs bare `sudo -n`, so its MCP
  entry pins `PATH=/run/wrappers/bin:/run/current-system/sw/bin` — that
  pin is what keeps privileged ops off the broken store sudo. If a
  privileged op dies with "sudo must be owned by uid 0", the server
  resolved the wrong sudo: fix the entry's env, don't retry. From a bare
  agent shell (no /run/wrappers/bin on PATH), always call the wrapper by
  full path. The `nixbld` group has nothing to do with sudo/activation —
  it backs the nix daemon's build users.
- **NOPASSWD rules need activation.** The rules render at activation —
  they exist on the running system only after a successful apply. Before
  the rules are live, sudo-path ops fail with "a password is required";
  that's the chicken-and-egg, not a bug.
- **sudo matches the command path LITERALLY — no symlink
  canonicalization.** sudoers matching compares the path as invoked
  against the pinned rule; it does NOT resolve
  `/run/current-system/sw/bin/...` symlinks to the store path. nix-agent
  pins this by resolving to store paths itself — a hand-written rule must
  pin the exact `${drv}/bin/…` form; a dir-path rule never matches.
- **`sudo -n -l <cmd>` returning rc=0 only means SOME rule matched**
  (`%wheel ALL=(ALL:ALL) SETENV: ALL` matches everything) — it does not
  prove NOPASSWD applies.
- **To read the LIVE rendered rules, use `/run/current-system/etc/sudoers`**
  — `/etc/sudoers` is a plain 0440 root file unreadable from an agent
  session; the running toplevel's copy is a world-readable store symlink:
  `rg -v '^#|^$' /run/current-system/etc/sudoers` shows exactly what sudo
  matches against.
- In a hardened context (`grep NoNewPrivs /proc/self/status` = 1) even
  authorized sudo cannot escalate.
- **Root evaluates the flake as root** — system `git`
  (`/run/current-system/sw/bin/git`, declared in `agent_packages.nix`)
  must stay installed or sudo'd `nixos-rebuild` fails to read the repo.
- Any other sudo or system-wide change: confirm with the user first.

## The human entrypoint

`./rebuild.sh <boot|switch|test>` (shed; runs as the user, sudo prompts):

- `boot`/`switch`: on success `git add . && git commit` (message
  prompted) + push; then `nvd diff` old generation → new. On failure:
  restores `/etc/nixos` from a pre-rebuild backup.
- `test`: **this host has no VM — `test` does a FULL SWITCH on the live
  system but creates NO boot entry.** Deliberate user action only.
- `--log-format bar-with-logs` streams build output live, so silent
  buildPhases don't look like a hang.

## Rootless verification (shell fallbacks)

These remain valid when the MCP tools are unavailable or you need to
INSPECT artifacts rather than just get a verdict:

- `nix build --dry-run .#nixosConfigurations.king.config.system.build.toplevel`
  — catches build-plan errors cheaply. Dry-run realizes nothing, so it
  never prints a closure diff.
- Full `nix build .#nixosConfigurations.king.config.system.build.toplevel`
  leaves the `~/nix-config/result` symlink (gitignored) — units live under
  `<toplevel>/systemd/` in this layout; `fd -H 'pattern' ~/nix-config/result`
  finds unit files, etc/ entries, bins. Zero hits where a change should
  land = the change is not in effect.
- `nvd diff /run/current-system result` — report the changeset
  (adds/removes/version bumps + closure size). Needs no sudo
  (/nix/var/nix/db is world-readable); `nvd diff -s` narrows to direct
  deps.
- System-side builds/evals cover the system side only; home-manager
  outputs (e.g. `~/.pi/agent/mcp.json`, skill symlinks) render only at
  activation. Don't hunt the store for a home-side artifact after a
  rootless build; the clean build plus the repo diff is the check.

## Pitfalls

- When a nix command seems to hang, don't wait it out or raise the
  timeout — re-run with a short timeout (~60 s) and inspect what it's
  planning: `nix build --print-out-paths .#<attr> 2>&1 | rg -v 'copying
  path'` shows the queued derivations and the fetch list ("these N paths
  will be fetched"). `nix derivation show <drv> | jq` proves whether the
  target drv itself is trivial. That split found `nix flake check`
  queueing a 67 GiB closure for a one-line check.
- **`nix eval` takes exactly ONE positional attr path** — a second `.#...`
  attr fails with `error: unexpected argument`. Evaluate attrs one at a
  time, or bundle with `nix eval --json --impure --expr 'let f =
  builtins.getFlake "/home/zachary/nix-config"; in { a =
  f.nixosConfigurations.king.config.<attr>.<leaf1>; b = ...; }'`.
  (Same one-attr discipline applies to nix-agent `eval_config` — see
  quirks.)
- **Never `nix build` a bare .drv file**: `nix build /nix/store/<name>.drv`
  fails "don't know how to build these paths … there is no substituter
  that can build it". Build through a flake reference instead; afterward
  `cat` the rendered outputs directly. To find a rendered config file:
  `nix eval --raw .#nixosConfigurations.king.config.systemd.services.<svc>.serviceConfig.ExecStart | grep -o '/nix/store/[^"]*<file-suffix>'`.
  The `--impure --expr` getFlake route around ExecStart hits
  string-context errors ("expected a list but found a string with
  context", `unsafeDiscardStringContext` failures) — the plain
  flake-attr eval + grep is the reliable form.
- `nix path-info <file.drv>` returns the drv path, not its outputs. Read
  the `Derive([("out","/nix/store/...` line at the top of the drv file to
  get the output path. To build one specific drv and get its rendered
  output: `nix-store --realise /nix/store/<name>.drv` prints the realized
  output path (observed Dec 2026: `nix build --no-link --print-out-paths
  <file.drv>` printed the .drv path itself instead of the output, and
  `nix derivation show` piped to jq came back null — `nix-store --realise`
  is the reliable form).
- **`builtins.getFlake` forms differ** — the path form works and is the
  standard way in: `(builtins.getFlake "/home/zachary/nix-config").inputs.<name>…`
  (verified repeatedly 2026-12-09). Other contexts hit string-context
  errors (`expected a list but found a string with context`,
  `unsafeDiscardStringContext` failures) — for rendered file contents
  prefer the plain flake-attr eval + grep route shown above.
- To find the current system's nixpkgs source: `nix path-info -rS
  /run/current-system | grep -oE '/nix/store/[a-z0-9]+-source'`.
- Store path lookup by name: `fd -H 'pattern' /nix/store` (sub-second to
  ~9s, always current). plocate is not in the config. Never `find
  /nix/store` — the tree is huge and the scan hangs until the user
  aborts.
- **`nix-locate` DB is prebuilt — use it, don't build locally.** The DB
  comes from the **nix-index-database** flake input (weekly upstream;
  NixOS module in `hosts/default.nix` overrides
  `programs.nix-index.package` with a wrapper pointing at the prebuilt
  store DB). A *local* `nix-index` DB build fails on this box in its
  package-query step (`nix-env … attribute 'coqPackages' not found` — a
  deprecated-alias eval break; the identical nix-env command succeeds
  standalone, cause unresolved — Nix-fork quirk when nix-env runs as a
  grandchild of the nix-index binary). Coverage caveat: the prebuilt DB
  indexes nixpkgs packages — self-maintained/overlay packages (pi-web)
  are absent; use `fd -H 'pattern' /nix/store` for those. Refresh:
  `nix flake update nix-index-database`.
- Store `bin/` executables are bash wrapper scripts that rewrite PATH,
  prepending their own dependency store paths — so a `PATH=/shim:$PATH`
  prefix does NOT intercept the nested tools they spawn (`command -v`
  inside the wrapper still resolves the store copy). To debug what a
  store binary actually invokes, `head` the wrapper script or shim by
  editing the wrapper, not PATH.
- `nix search nixpkgs <attr>` on this box dumps pages of "evaluating
  legacyPackages…" noise. Use `nix eval --raw nixpkgs#<attr>.version` (or
  `nix eval nixpkgs#<attr>` + grep) for targeted answers; it's also the
  fastest way to prove a package is/isn't in pinned nixpkgs (`error:
  flake … does not provide attribute` = absent; `error: X has been
  replaced with Y` = renamed).
- `nix eval --raw` is unreliable for list/attrset options
  (`environment.shells`, `environment.systemPackages`) — it can come back
  empty. Use `nix eval --json
  ~/nix-config#nixosConfigurations.king.config.<attr> | jq -r '.[]'` to
  confirm a package or shell actually landed, and inspect rendered /etc
  files in the built toplevel.
- **`home.file` keys are paths relative to `$HOME` — the leading dot
  matters.** `home.file."config/foo"` lands in `~/config/foo` (no dot),
  and the app silently runs on defaults (real case: dropshade config
  wired without the dot → app ignored it). When an app "ignores" a
  home-manager-managed config, check BOTH `~/.config/<app>` and
  `~/config/<app>` before suspecting file *syntax*.
- **Finding the ACTIVE home-manager generation**: the standard locations
  don't exist on king (`~/.local/state/nix/profiles/home-manager` and
  `/nix/var/nix/profiles/per-user/` are absent). Use `readlink
  ~/.local/state/home-manager/gcroots/current-home` → the active
  `*-home-manager-generation` store path; inspect its `home-files/` tree,
  `activate` script, and `gen-version`. Newest-by-mtime
  `/nix/store/*home-manager-generation` is NOT necessarily the active
  one — don't rank store paths by `ls -dt`; follow the gcroot link.
