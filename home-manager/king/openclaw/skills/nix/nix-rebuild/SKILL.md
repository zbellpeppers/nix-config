---
name: nix-rebuild
description: "Use when rebuilding, activating, or rolling back this NixOS config from an agent session — applying changes, previewing activation, diffing generations, recovering from a bad apply — or when verifying nix-config changes rootless and answering sudo/activation questions. Trigger signals: 'rebuild', 'apply the config', 'activate', 'agent-rebuild', 'nixos-rebuild', 'dry-activate', 'nvd diff', 'rollback', 'what would change', 'apply with test', 'verify the change', 'does it build', 'sudo fails', 'NOPASSWD', 'passwordless', 'how do I apply this'."
---

# nix-rebuild

Rebuild this config through `~/nix-config/agent-rebuild.xsh` — the agent
entrypoint. It enforces the policy (flake pinned, subcommand allow-list,
nvd diff after every change) so you never assemble a raw `nixos-rebuild`
invocation yourself. `switch`/`boot` stay human-only via `./rebuild.xsh`.

Use it after editing the flake (hosts/king, home-manager/king, modules/,
overlays/) — before calling a change done — and whenever a
sudo/activation question comes up. Policy: agents verify rootless and
apply via `agent-rebuild.xsh`; activation of `switch`/`boot` is the
human's. Confirm any other system-wide change before proposing it.

## Subcommands

| Command | Privilege | What it does | Diff |
|---|---|---|---|
| `build` | rootless | `nixos-rebuild build` | `nvd diff /run/current-system result` |
| `dry-activate` | sudo (NOPASSWD wrapper) | builds + prints what activation would do (units restarted, etc); moves **no** generation | none — its output *is* the preview |
| `test` | sudo (NOPASSWD wrapper) | **live apply** — full activation, no boot entry | `nvd diff` old→new profile |
| `rollback` | sudo (NOPASSWD wrapper) | `switch --rollback` to the previous generation | `nvd diff` of what moved |

The sudo wrapper (`hosts/king/ai/agent-rebuild.nix`) hardcodes
`--flake /home/zachary/nix-config` and pins exact arguments in sudoers —
there is nothing to inject. The script `flock`s `/tmp/agent-rebuild.lock`:
if another rebuild is running, it fails fast with
`AGENT-REBUILD: another rebuild is already running` — wait for it (it
wakes you if you started it as a background exec) rather than retrying in a loop.

## The flow

1. **Eval smoke first** (rootless, ~10–15 s):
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
2. **`agent-rebuild.xsh build`** — package-level changeset via nvd. A large
   removed list or shrinking closure: investigate before applying.
3. **`agent-rebuild.xsh dry-activate`** — activation preview (which units
   restart, etc). Apply freely only after the nvd diff in step 2 showed
   no catastrophic package changes.
4. **`agent-rebuild.xsh test`** — the apply. On this host `test` is a real
   switch (no VM); the script diffs old→new generation for you.
5. **Bad apply?** `agent-rebuild.xsh rollback` puts the previous generation
   back.

## Verifying a change (rootless detail)

- `nix build --dry-run .#nixosConfigurations.king.config.system.build.toplevel`
  — catches build-plan errors cheaply. Dry-run realizes nothing, so it
  never prints a closure diff.
- Full `nix build .#nixosConfigurations.king.config.system.build.toplevel`
  leaves the `~/nix-config/result` symlink (gitignored) — use it when you
  need to INSPECT what was generated: units live under `<toplevel>/systemd/`
  in this layout; `fd -H 'pattern' ~/nix-config/result` finds unit files,
  etc/ entries, bins. Zero hits where a change should land = the change
  is not in effect.
- `nvd diff /run/current-system result` — report the changeset
  (adds/removes/version bumps + closure size). Needs no sudo
  (/nix/var/nix/db is world-readable); `nvd diff -s` narrows to direct
  deps.
- System-side builds/evals cover the system side only; home-manager
  outputs (e.g. `~/.openclaw/openclaw.json`, the skills bundle) render only
  at activation. Don't hunt the store for a home-side artifact after a
  rootless build; the clean build plus the repo diff is the check.

## Privilege + sudo quirks

- **sudo = the setuid wrapper `/run/wrappers/bin/sudo`** (mode 4511). The
  immutable store cannot permit setuid, so the store `sudo`
  (`/run/current-system/sw/bin/sudo`) errors "sudo must be owned by uid 0
  and have the setuid bit set" — never call bare `sudo` from an agent
  session (sessions are non-login; the harness PATH lacks
  /run/wrappers/bin, so plain `sudo` can resolve to the broken store
  binary). Always call the wrapper by full path. The `nixbld` group has
  nothing to do with sudo/activation — it backs the nix daemon's build
  users.
- **NOPASSWD rules need activation.** The sudoers rules render from
  `hosts/king/ai/agent-rebuild.nix` at activation — they exist on the
  running system only after a `./rebuild.xsh` (or an earlier successful
  `test`). Before the rules are live, sudo-path subcommands fail with "a
  password is required"; that's the chicken-and-egg, not a bug.
- **Rules pin the wrapper's store path AND exact arguments.** Any other
  invocation (e.g. `agent-rebuild-priv bogus`, or an extra flag) matches
  no rule and falls back to password auth — "a password is required"
  there is correct behavior, not a broken rule. Diagnosis: setuid-bit
  error = the wrapper wasn't used; "a password is required" = rules not
  live yet, the arguments aren't the pinned ones, OR the command was
  invoked via a path that doesn't literally equal the pinned one.
- **sudo 1.9.17 matches the command path LITERALLY — no symlink
  canonicalization.** sudoers matching compares the path as invoked against
  the pinned rule; it does NOT resolve `/run/current-system/sw/bin/...`
  symlinks to the store path. Calling via the symlink path while the rule
  pins the store path = no match = password prompt, even though `sudo -l`
  shows the rule "live" (hit + fixed Dec 2026: `agent-rebuild.xsh` now
  `readlink -f`s the wrapper before sudo; the direct store-path invocation
  was verified to pass sudo). `sudo -n -l <cmd>` returning rc=0 only means
  SOME rule matched (`%wheel ALL=(ALL:ALL) SETENV: ALL` matches
  everything) — it does not prove NOPASSWD applies.
- **To read the LIVE rendered rules, use `/run/current-system/etc/sudoers`**
  — `/etc/sudoers` is a plain 0440 root file (`readlink -f` returns
  itself, not a symlink) unreadable from an agent session; the running
  toplevel's copy is a world-readable store symlink:
  `rg -v '^#|^$' /run/current-system/etc/sudoers` shows exactly what sudo
  matches against. `wc -c /run/current-system/etc/sudoers /etc/sudoers`
  (equal sizes) confirms the live copy is what's deployed.
- **Pin the executable path, not the derivation dir.**
  `writeShellScriptBin` interpolates to the drv *directory*; the sudoers
  command must be `${drv}/bin/agent-rebuild-priv` — a dir-path rule never
  matches and sudo falls back to password auth (hit Dec 2026:
  `dry-activate` asked for a password while the rule looked live in
  `sudo -l`).
- In a hardened context (`grep NoNewPrivs /proc/self/status` = 1) even
  authorized sudo cannot escalate.
- **Root evaluates the flake as root** — system `git`
  (`/run/current-system/sw/bin/git`, declared in `agent_packages.nix`)
  must stay installed or sudo'd `nixos-rebuild` fails to read the repo.
- Any other sudo or system-wide change: confirm with the user first.

## The human entrypoint

`./rebuild.xsh <boot|switch|test>` (xonsh; runs as the user, sudo prompts):

- `boot`/`switch`: on success `git add . && git commit` (message
  prompted) + push; then `nvd diff` old generation → new. On failure:
  restores `/etc/nixos` from a pre-rebuild backup.
- `test`: **this host has no VM — `test` does a FULL SWITCH on the live
  system but creates NO boot entry.** Deliberate user action only.
- `--log-format bar-with-logs` streams build output live, so silent
  buildPhases don't look like a hang.

## Long runs → background exec

Builds and applies take minutes. Run them as a background exec
(`agent-rebuild.xsh test`; openclaw: `exec` with `background`, pi: `bg_run`)
— the completion wake resumes the session; never block inline, never poll.
Parse the terminal line: `AGENT-REBUILD:
<sub> ok` / `AGENT-REBUILD: <sub> FAILED` / `another rebuild is already
running`.

## Gotchas

- **`dry-activate` produces no diff** — it activates nothing. The
  package-level diff comes from `build`; don't wait for nvd output after
  `dry-activate`.
- **Concurrent rebuilds** (human `./rebuild.xsh` + agent, or two agents):
  the lock covers agent-vs-agent; `./rebuild.xsh` doesn't take this lock,
  so a human rebuild racing an agent one is still possible — check
  `pgrep -f nixos-rebuild` if something looks wedged.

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