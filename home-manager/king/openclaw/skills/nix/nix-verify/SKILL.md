---
name: nix-verify
description: "Use when verifying nix-config changes or answering sudo/activation questions from an agent session. Trigger signals: 'verify the change', 'does it build', 'rebuild', 'dry-activate', 'sudo fails', 'NOPASSWD', 'passwordless', 'how do I apply this'."
---

# nix-verify

Verify nix-config changes rootless; know what an agent can run and what gets handed to a human.

## When to Use

- After editing the nix-config flake (hosts/king, home-manager/king, modules/, overlays/), before calling the change done.
- When it is unclear whether a sudo/activation path is available in an agent session.

## Privilege picture (agent-run activation restored 2026-12-09)

> **openclaw note (updated 2026-12-09):** the nix-agent MCP server IS
> wired into this openclaw gateway via `home-manager/king/openclaw/mcp.nix`
> (active after the next HM activation). Steps below that name
> nix-agent tools (`check`, `build`, `diff`, `generations`, `switch`)
> resolve in openclaw sessions once active; the rootless fallbacks via
> `exec` + the nix CLI (step 0's eval smoke test,
> `nix build --no-link --dry-run`, `nix-env --list-generations -p
> /nix/var/nix/profiles/system`) and `/run/wrappers/bin/sudo` by full path
> keep working regardless. Confirm before switch/rollback unless Zachary
> asked (soul.md).

- **Agent-run activation via nix-agent is back** (commit ca74114): `programs.nix-agent.privilegedAutomation` is re-enabled for zachary — NOPASSWD sudoers rules for `dry-activate`/`switch` pinned to this flake + rollback/generation-switch. The rules only exist after `./rebuild.sh` + a pi restart, and nix-agent's bare `sudo` must resolve to the setuid wrapper (the pi MCP entry prepends `/run/wrappers/bin` to PATH — `home-manager/king/pi/default.nix`). Policy (soul.md is the user's official position): verify with `dry-activate`, apply with `switch`, confirm any switch Zachary hasn't asked for.
- The `nixbld` group has nothing to do with sudo/activation — it backs the nix daemon's build users.
- nix-agent MCP split — callable rootless: `build`, `diff`, `eval_config`, `locate_option`, `check lint`, `check dry-build`, `generations list`; sudo-path (need the wrapper + live rules): `switch`, `check dry-activate`, `generations rollback`. Tool surface and envelope detail: skill `nix-agent`.

## The human entrypoint

`./rebuild.sh <boot|switch|test>` (shed; runs as the user, sudo prompts):

- `boot`/`switch`: on success `git add . && git commit` (message prompted) + push; then `nvd diff` old generation → new.
- On failure: restores `/etc/nixos` from a pre-rebuild backup.
- `test`: **this host has no VM — `test` does a FULL SWITCH on the live system but creates NO boot entry.** Deliberate user action only.
- `--log-format bar-with-logs` streams build output live, so silent buildPhases don't look like a hang.

## Verifying a change (agent flow, all rootless)

0. For minor edits, start with the fast eval smoke test (~10–15 s, pure eval): `nix eval --raw .#nixosConfigurations.king.config.system.build.toplevel.drvPath` in ~/nix-config. It forces full evaluation — syntax, imports, option names/types, module merge — and catches eval-time errors without building. It does NOT catch build-time failures. Do NOT use `nix flake check` on this box: plain check queues build closures (observed 67 GiB fetch plan), and `--no-build` still fails misleadingly ("path ... is not valid") because this fork's derivationStrict validates embedded store paths — the flake deliberately has no `checks` output for this reason.
1. If you created new files (or new dirs whose files the flake imports), run `git add -N .` first — the flake imports a git snapshot and untracked/new files are invisible (imports fail with "does not exist in Git repository").
2. `check('lint')` if style matters; `check('dry-build')` — catches eval + build-plan errors cheaply. dry-build realizes nothing, so it never prints a closure diff.
3. `build()` — or rootless `nix build .#nixosConfigurations.king.config.system.build.toplevel`, which leaves the `~/nix-config/result` symlink (gitignored) — when you need to INSPECT what was generated: units live under `<toplevel>/systemd/` in this layout; `fd -H 'pattern' ~/nix-config/result` finds unit files, etc/ entries, bins. Zero hits where a change should land = the change is not in effect.
4. `diff()` — report the changeset (adds/removes/version bumps + closure size). A large removed list or shrinking closure means investigate before calling it done.
5. Apply: the change is verified — apply with `switch` when Zachary has
   asked for it (confirm any switch he hasn't asked for; nix-agent in pi,
   wrapper-sudo from openclaw), or hand off with the changeset and point at
   `./rebuild.sh`. Home-manager-side outputs (e.g. `~/.pi/agent/mcp.json`,
   skill symlinks) render only at activation — system-side builds never
   show them.
6. Regret after activation: boot the previous generation, or `sudo
   nixos-rebuild switch --flake ~/nix-config --rollback` (agent paths:
   nix-agent `generations rollback` in pi; wrapper-sudo from openclaw,
   after confirming).

## Sudo quirks

- Store `sudo` (`/run/current-system/sw/bin/sudo`) is unusable: the immutable store cannot permit setuid, so it errors "sudo must be owned by uid 0 and have the setuid bit set". Never call it.
- Working sudo = the setuid wrapper `/run/wrappers/bin/sudo` (mode 4511). Agent sessions are non-login and don't source /etc/profile, and the harness PATH lacks /run/wrappers/bin — plain `sudo` can resolve to the broken store binary. Always call the wrapper by full path.
- Even with the wrapper, escalation needs NOPASSWD rules that exist on the **running** system (sudoers renders at activation): before a rebuild, `sudo -n` still fails — a setuid-bit error means the wrapper wasn't used; "a password is required" means the rules aren't live yet. In a hardened context (`grep NoNewPrivs /proc/self/status` = 1) even authorized sudo cannot escalate.
- Any other sudo or system-wide change: confirm with the user first.

## Pitfalls

- When a nix command seems to hang, don't wait it out or raise the timeout — re-run with a short timeout (~60 s) and inspect what it's planning: `nix build --print-out-paths .#<attr> 2>&1 | rg -v 'copying path'` shows the queued derivations and the fetch list ("these N paths will be fetched"). `nix derivation show <drv> | jq` proves whether the target drv itself is trivial. That split found `nix flake check` queueing a 67 GiB closure for a one-line check.
- **`nix eval` takes exactly ONE positional attr path** — a second `.#...` attr fails with `error: unexpected argument`. Evaluate attrs one at a time, or bundle with `nix eval --json --impure --expr 'let f = builtins.getFlake "/home/zachary/nix-config"; in { a = f.nixosConfigurations.king.config.<attr>.<leaf1>; b = ...; }'`.
- **Never `nix build` a bare .drv file**: `nix build /nix/store/<name>.drv` fails "don't know how to build these paths … there is no substituter that can build it". Build through a flake reference instead — or nix-agent `build()`, which realizes the whole closure; afterward `cat` the rendered outputs directly. To find a rendered config file: `nix eval --raw .#nixosConfigurations.king.config.systemd.services.<svc>.serviceConfig.ExecStart | grep -o '/nix/store/[^"]*<file-suffix>'`. The `--impure --expr` getFlake route around ExecStart hits string-context errors ("expected a list but found a string with context", `unsafeDiscardStringContext` failures) — the plain flake-attr eval + grep is the reliable form.
- `nix path-info <file.drv>` returns the drv path, not its outputs. Read the `Derive([("out","/nix/store/...` line at the top of the drv file to get the output path.
- **`builtins.getFlake` forms differ** — the path form works and is the
  standard way in: `(builtins.getFlake "/home/zachary/nix-config").inputs.<name>…`
  (verified repeatedly 2026-12-09). Other contexts hit string-context
  errors (`expected a list but found a string with context`,
  `unsafeDiscardStringContext` failures) — for rendered file contents prefer
  the plain flake-attr eval + grep route shown above.
- To find the current system's nixpkgs source: `nix path-info -rS /run/current-system | grep -oE '/nix/store/[a-z0-9]+-source'`.
- Store path lookup by name: `fd -H 'pattern' /nix/store` (sub-second to ~9s, always current). plocate is not in the config. Never `find /nix/store` — the tree is huge and the scan hangs until the user aborts.
- **`nix-locate` DB is prebuilt — use it, don't build locally.** The DB comes from the **nix-index-database** flake input (weekly upstream; NixOS module in `hosts/default.nix` overrides `programs.nix-index.package` with a wrapper pointing at the prebuilt store DB). A *local* `nix-index` DB build fails on this box in its package-query step (`nix-env … attribute 'coqPackages' not found` — a deprecated-alias eval break; the identical nix-env command succeeds standalone, cause unresolved — Nix-fork quirk when nix-env runs as a grandchild of the nix-index binary). Coverage caveat: the prebuilt DB indexes nixpkgs packages — self-maintained/overlay packages (pi-web, shed) are absent; use `fd -H 'pattern' /nix/store` for those. Refresh: `nix flake update nix-index-database`.
- Store `bin/` executables are bash wrapper scripts that rewrite PATH, prepending their own dependency store paths — so a `PATH=/shim:$PATH` prefix does NOT intercept the nested tools they spawn (`command -v` inside the wrapper still resolves the store copy). To debug what a store binary actually invokes, `head` the wrapper script or shim by editing the wrapper, not PATH.
- `nix search nixpkgs <attr>` on this box dumps pages of "evaluating legacyPackages…" noise. Use `nix eval --raw nixpkgs#<attr>.version` (or `nix eval nixpkgs#<attr>` + grep) for targeted answers; it's also the fastest way to prove a package is/isn't in pinned nixpkgs (`error: flake … does not provide attribute` = absent; `error: X has been replaced with Y` = renamed).
- `nix eval --raw` is unreliable for list/attrset options (`environment.shells`, `environment.systemPackages`) — it can come back empty. Use `nix eval --json ~/nix-config#nixosConfigurations.king.config.<attr> | jq -r '.[]'` to confirm a package or shell actually landed, and inspect rendered /etc files in the built toplevel.
- The closure diff (nvd) needs no sudo — /nix/var/nix/db is world-readable, so run it as yourself. `nvd diff -s` narrows output to direct deps. dry-build realizes nothing, so it never prints a diff.
- System-side builds/evals cover the system side only; home-manager outputs (e.g. `~/.pi/agent/mcp.json`, skill symlinks) render only when the user runs `./rebuild.sh`. Don't hunt the store for a home-side artifact after a rootless build; the clean build plus the repo diff is the check.
- **`home.file` keys are paths relative to `$HOME` — the leading dot matters.** `home.file."config/foo"` lands in `~/config/foo` (no dot), and the app silently runs on defaults (real case: dropshade config wired without the dot → app ignored it). When an app "ignores" a home-manager-managed config, check BOTH `~/.config/<app>` and `~/config/<app>` before suspecting file *syntax*.
- **Finding the ACTIVE home-manager generation**: the standard locations don't exist on king (`~/.local/state/nix/profiles/home-manager` and `/nix/var/nix/profiles/per-user/` are absent). Use `readlink ~/.local/state/home-manager/gcroots/current-home` → the active `*-home-manager-generation` store path; inspect its `home-files/` tree, `activate` script, and `gen-version`. Newest-by-mtime `/nix/store/*home-manager-generation` is NOT necessarily the active one — don't rank store paths by `ls -dt`; follow the gcroot link.