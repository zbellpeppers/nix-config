---
name: nix-verify
description: "Use when verifying nix-config changes via agent rebuilds."
---

# nix-verify

Verify nix-config changes with agent rebuilds; know which rebuild paths exist and which need sudo.

> Provenance: adapted 2026-12-08 from the pi copy (`archive/pi/home-manager/king/pi/skills/nix/nix-verify/SKILL.md`; pi retired 2026-12-08). The pi original was sudo-centric; this copy carries facts verified against the live Hermes session.

## When to Use

- After editing the nix-config flake (hosts/king, home-manager/king, modules/, overlays/), before calling the change done.
- When it is unclear why sudo fails — or must not be used — in an agent session.

## Session capability check (first step)

`grep NoNewPrivs /proc/self/status` — Hermes desktop sessions have `NoNewPrivs: 1` (verified 2026-12-08): the setuid sudo wrapper fails with "no new privileges flag is set", so every `sudo /etc/agent-nix-rebuild …` path — including the NOPASSWD `dry-activate` — is unreachable there. In that case:

- Primary verification = rootless `agent-nix-rebuild build` (on PATH; plain `nix build` of the system toplevel as zachary — build/dry-build need no sudo) + the eval smoke test + the trailing nvd diff.
- `dry-activate`/`test`/`switch`/`boot` need root: hand them to the user (their shell: `nixos-rebuild <cmd> --flake ~/nix-config`, or `./rebuild.sh`). Never attempt.
- NoNewPrivs-free sessions (plain login shells) can use the sudo rows below.

## Rebuild modes — what each is for

| Command | Run as | Purpose |
|---|---|---|
| `sudo /etc/agent-nix-rebuild dry-activate` | sudo (NOPASSWD; root-capable sessions only) | **PRIMARY verification.** Full eval + build + the dry-activate phase of switch-to-configuration: shows exactly what would change, activates nothing. Ends with an nvd closure diff vs the running system — check the removed list. Pre-authorized; unreachable under NoNewPrivs (see above). |
| `agent-nix-rebuild build` | rootless | Inspecting generated artifacts: the toplevel tree, bins, units, etc/ entries. Also a quick eval+store check. Ends with an nvd closure diff vs the running system. |
| `sudo /etc/agent-nix-rebuild test` | sudo (NOPASSWD; root-capable sessions only) | **This host has no VM: `test` does a FULL SWITCH on the live system but creates NO boot entry** — if it goes very badly, a reboot still lands on the previous generation. That safety property is exactly why it is consent-gated: it can brick the *session*, not the *boot*. **Only with the user's expressed consent for that specific run** — never self-authorize. |
| `./rebuild.sh` (nrs/nrt/nrb) | human | Real activation (switch/test/boot). Never from an agent session. |

## nix-agent vs agent-nix-rebuild — division of labor

- **nix-agent MCP server** (low-trust; `hosts/king/ai/nix-agent.nix`, flake input pinned v0.15.0): the tool of choice for everything **non-privileged** — `build` (background jobs with log tails), `diff` (structured package diff vs the running closure), `eval_config` (merged attr value), `locate_option` (which file sets an option), `check lint` (statix/deadnix) and `check dry-build`. Reach for these over raw shell nix commands; output envelopes are token-fringed.
- **agent-nix-rebuild stays the sole NOPASSWD `dry-activate`/`test` path.** nix-agent's sudo-gated tools (`check dry-activate`, `switch`, `generations rollback`) fail cleanly in agent sessions — there is no NOPASSWD rule for them.
- **Never enable `programs.nix-agent.privilegedAutomation`**: its sudoers rules bundle NOPASSWD `nixos-rebuild switch` with `dry-activate` (and rollback/generation-switch), which would hand agents passwordless activation — against the human-only-activation rule. The wrapper's script-level guard (rejects switch/boot) is the protection nix-agent cannot express.

## Verifying a change (default flow)

0. For minor edits (option values, comments, small module tweaks), start with the fast eval smoke test (~10–15 s, pure eval): `nix eval --raw .#nixosConfigurations.king.config.system.build.toplevel.drvPath` in ~/nix-config. It forces full evaluation — syntax, imports, option names/types, module merge — and catches eval-time errors without building. It does NOT catch build-time failures (compile/link errors like shed's rusqlite -lsqlite3). Do NOT use `nix flake check` on this box: plain check queues build closures (observed 67 GiB fetch plan), and `--no-build` still fails misleadingly ("path ... is not valid") because this fork's derivationStrict validates embedded store paths against the store — any check embedding a toplevel drvPath breaks whenever the config is newer than the last build. There is deliberately no `checks` output in the flake for this reason.
1. If you created new files (or new dirs whose files the flake imports), run `git add -N .` first — the flake imports via a git snapshot and untracked/new files are invisible (imports fail with "does not exist in Git repository"). Modified tracked files are visible in a dirty tree.
2. Primary check by session. NoNewPrivs (Hermes): rootless `agent-nix-rebuild build` — full closure + nvd diff, nothing activated; a clean build is the definition of done, and `dry-activate` goes to the user. Root-capable session: `sudo /etc/agent-nix-rebuild dry-activate` — a clean dry-activate (no errors, sensible "would change" list) is the definition of done for a config change. It activates nothing and leaves /etc/nixos untouched. The trailing nvd diff is the package-level counterpart — a large removed list or shrinking closure size means investigate before calling it done.
3. Use `agent-nix-rebuild build` when you need to INSPECT what was generated: it leaves a `~/nix-config/result` symlink (gitignored) pointing at the toplevel. Units live under `<toplevel>/systemd/` in this layout (not `nixosUnits/`); `fd -H 'pattern' ~/nix-config/result` finds the artifacts (unit files, etc/ entries, bins). Zero hits where a change should land = the change is not in effect.
4. Escalate to `test` only when the user explicitly consents to a test run for this change (e.g. "run test"), and say so when you do.
5. None of this is activation. The live system stays on the current generation until a human runs `./rebuild.sh` (switch/boot also commit and push). Never activate from the sandbox. Commits/pushes follow the commit flow (the `generate-git-commit` skill was archived with pi: `archive/pi/home-manager/king/pi/skills/pi/generate-git-commit/SKILL.md`), which the agent may execute in its normal session — machine-generated churn stays excluded.

## Sudo quirks

- Store `sudo` (`/run/current-system/sw/bin/sudo`) is unusable: the immutable store cannot permit setuid, so it errors "sudo must be owned by uid 0 and have the setuid bit set". Never call it.
- Working sudo = the setuid wrapper `/run/wrappers/bin/sudo` (mode 4511). Agent sessions are non-login and don't source /etc/profile, and the harness PATH lacks /run/wrappers/bin — plain `sudo` can resolve to the broken store binary. Always call the wrapper by full path.
- In agent sandboxes (NoNewPrivs) setuid wrappers cannot escalate at all: sudo fails with `no new privileges flag is set` — the norm in Hermes desktop sessions, not an edge case (verified 2026-12-08; the NOPASSWD sudoers rule is real but unreachable there). If `sudo /etc/agent-nix-rebuild` fails that way, fall back to the rootless `agent-nix-rebuild build`.
- Root path: `/run/wrappers/bin/sudo /etc/agent-nix-rebuild <build|dry-build|dry-activate|test>` — sudoers rule is NOPASSWD for zachary; it runs `nixos-rebuild --flake ~/nix-config` (no /etc/nixos sync). Policy for which of these to run: the modes table above (dry-activate primary; test only with expressed consent).

## Pitfalls

- When a nix command seems to hang, don't wait it out or raise the timeout — re-run with a short timeout (~60 s) and inspect what it's planning: `nix build --print-out-paths .#<attr> 2>&1 | rg -v 'copying path'` shows the queued derivations and the fetch list ("these N paths will be fetched"). `nix derivation show <drv> | jq` proves whether the target drv itself is trivial. That split found `nix flake check` queueing a 67 GiB closure for a one-line check.
- `nix path-info <file.drv>` returns the drv path, not its outputs. Read the `Derive([("out","/nix/store/...` line at the top of the drv file to get the output path.
- **`nix eval` takes exactly ONE positional attr path** — a second `.#...` attr fails with `error: unexpected argument`. Evaluate attrs one at a time, or bundle with `nix eval --json --impure --expr 'let f = builtins.getFlake "/home/zachary/nix-config"; in { a = f.nixosConfigurations.king.config.<attr>.<leaf1>; b = ...; }'`.
- **Never `nix build` a bare .drv file**: `nix build /nix/store/<name>.drv` fails "don't know how to build these paths … there is no substituter that can build it" (and `--rebuild 0` parses `0` as a path argument). Build through a flake reference instead — or just run dry-activate / `agent-nix-rebuild build`, which realize the whole closure; afterward `cat` the rendered outputs directly. To find a rendered config file: `nix eval --raw .#nixosConfigurations.king.config.systemd.services.<svc>.serviceConfig.ExecStart | grep -o '/nix/store/[^"]*<file-suffix>'`. The `--impure --expr` getFlake route around ExecStart hits string-context errors ("expected a list but found a string with context", `unsafeDiscardStringContext` failures) — the plain flake-attr eval + grep is the reliable form.
- `builtins.getFlake` (with `--impure --expr`): `.inputs.<name>.outPath` and `.sourceInfo` work (verified nix 2.35.6, 2026-12-08); `.name` still fails. To find the current system's nixpkgs source: `nix path-info -rS /run/current-system | grep -oE '/nix/store/[a-z0-9]+-source'`.
- Store path lookup by name: `fd -H 'pattern' /nix/store` (sub-second to ~9s, always current). plocate is not in the config. Never `find /nix/store` — the tree is huge and the scan hangs until the user aborts.
- `rg -r` is `--replace`, not recursive (recursion and line numbers are already defaults): `rg -rn pattern` silently rewrites every match to `n`, corrupting the evidence you are about to trust. Use plain `rg` or `rg -n`.
- **`nix-locate` DB is prebuilt — use it, don't build locally.** The DB comes from the **nix-index-database** flake input (weekly upstream; NixOS module in `hosts/default.nix` overrides `programs.nix-index.package` with a wrapper pointing at the prebuilt store DB). A *local* `nix-index` DB build fails on this box in its package-query step (`nix-env … attribute 'coqPackages' not found` — a deprecated-alias eval break; the identical nix-env command succeeds standalone, cause unresolved — Nix-fork quirk when nix-env runs as a grandchild of the nix-index binary). Coverage caveat: the prebuilt DB indexes nixpkgs packages — self-maintained/overlay packages (shed, opnsense-mcp-server) are absent; use `fd -H 'pattern' /nix/store` for those. Refresh: `nix flake update nix-index-database`.
- **Store `bin/` executables are bash wrapper scripts that rewrite PATH**, prepending their own dependency store paths — so a `PATH=/shim:$PATH` prefix does NOT intercept the nested tools they spawn (`command -v` inside the wrapper still resolves the store copy). To debug what a store binary actually invokes, `head` the wrapper script or shim by editing the wrapper, not PATH.
- `nix search nixpkgs <attr>` on this box dumps pages of "evaluating legacyPackages…" noise. Use `nix eval --raw nixpkgs#<attr>.version` (or `nix eval nixpkgs#<attr>` + grep) for targeted answers; it's also the fastest way to prove a package is/isn't in pinned nixpkgs (`error: flake … does not provide attribute` = absent; `error: X has been replaced with Y` = renamed).
- `nix eval --raw` is unreliable for list/attrset options (`environment.shells`, `environment.systemPackages`) — it can come back empty. Use `nix eval --json ~/nix-config#nixosConfigurations.king.config.<attr> | jq -r '.[]'` to confirm a package or shell actually landed, and inspect rendered /etc files in the built toplevel (see step 3).
- The closure diff (nvd) needs no sudo — /nix/var/nix/db is world-readable, so run it as yourself. `nvd diff -s` narrows output to direct deps. dry-build realizes nothing, so it never prints a diff; test runs a VM and skips it too.
- **`agent-nix-rebuild build` builds HM derivations but materializes no `$HOME` files.** HM is wired via `nixosModules.home-manager`, so after `build` the HM generation and its rendered artifacts ARE in the store and inspectable (e.g. hermes `hermes-config.yaml` — it is JSON; inspect with `jq`). Only the landing of files in `$HOME` (home.file targets, the live `~/.hermes/config.yaml`) waits for the human's `./rebuild.sh`. When picking a rendered generation: stale ones accumulate in the store — select by content signature (`jq -e 'has("<new-key>")' <path>`), never by `fd` order or mtime (store files carry epoch mtimes — `ls -t` ranks noise); the drv file's `Derive([("out",...)])` header line gives the exact output path.
- **Evaluating home-manager user options**: `nixosConfigurations.king.config.home-manager.users.<name>` exposes the merged user config directly — there is NO `.config` level under the user (`...users.zachary.config.<opt>` fails with "does not provide attribute"); probe the shape with `--apply 'builtins.attrNames'` before digging. To serialize an attrset option: `nix eval --raw <attr> --apply 'builtins.toJSON'` — without `--raw` the JSON prints as an escaped string, and plain `--json` fails outright when the attrset contains functions ("cannot convert a function to JSON").
- **`home.file` keys are paths relative to `$HOME` — the leading dot matters.** `home.file."config/foo"` lands in `~/config/foo` (no dot), and the app silently runs on defaults (real case: dropshade config wired without the dot → app ignored it, user reported "not using those settings"). When an app "ignores" its home-manager-managed config, check BOTH `~/.config/<app>` and `~/config/<app>` before suspecting file *syntax*.
- **Finding the ACTIVE home-manager generation**: the standard locations don't exist on king (`~/.local/state/nix/profiles/home-manager` and `/nix/var/nix/profiles/per-user/` are absent). Use `readlink ~/.local/state/home-manager/gcroots/current-home` → the active `*-home-manager-generation` store path; inspect its `home-files/` tree (actual activated file layout), `activate` script, and `gen-version`. Newest-by-mtime `/nix/store/*home-manager-generation` is NOT necessarily the active one — don't rank store paths by `ls -dt`; follow the gcroot link.
