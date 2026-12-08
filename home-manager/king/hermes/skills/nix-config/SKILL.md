---
name: nix-config
description: "Use when editing nix-config: layout, rebuilds, secrets."
---

# nix-config repo workflow

## When to Use

Any time you edit, debug, or validate anything under `~/nix-config` — the repo layout, rebuilds, secrets, shell conventions.

Personal flake monorepo at `~/nix-config`.

> Provenance: adapted 2026-12-08 from the pi copy (`home-manager/king/pi/skills/nix/nix-config/SKILL.md`). Capability-dependent claims (sudo paths, skill references) verified against the live Hermes session; pi-tree skills referenced below are not installed here.

**Nix:** this box runs **Nix** as its Nix implementation. Every `nix`/`nix-*` command on this system resolves to Nix (`nix eval`, `nix build`, `nix hash path`, `nix-prefetch-url`…). `nixos-rebuild` (nixos-rebuild-ng) is unchanged.

## Layout

- `flake.nix` — inputs (grouped by role, each with `nixpkgs.follows` where upstream carries a nixpkgs input) + `nixosConfigurations = hosts`. Deliberately **no `checks` output**: this Nix fork's `derivationStrict` validates embedded store paths, so a check embedding a toplevel drvPath fails whenever the config is newer than the last build ("path ... is not valid").
- `hosts/default.nix` — the flake's entry factory: `mkHost` + a `hosts` registry attrset (one entry per machine). Adding a machine = one registry entry + `hosts/<hostname>/`; an eval-time assert fails if the dir is missing/untracked. Don't preemptively split `mkHost` into its own file — wait until host #2 exists (trigger-based refactor).
- `hosts/king/` — NixOS system config for `king` (NixOS x86_64-linux)
- `home-manager/king/` — user (home-manager) config
- `modules/` + `overlays/` — shared modules/overlays; self-maintained packages live in `modules/`
- `secrets/` — ragenix (agenix-compatible) encrypted secrets
- `rebuild.sh` — human activation entrypoint

## Eval smoke test & follows

- Fast eval smoke test for minor edits (~10–15 s, pure eval): `nix eval --raw .#nixosConfigurations.king.config.system.build.toplevel.drvPath` — catches syntax, imports, option-name/type errors without building (NOT build-time failures). **Never plain `nix flake check` on this box**: its build phase queues unrelated closures (observed: 67 GiB fetch plan for a trivial check). Details: skill `nix-verify` step 0.
- After every `flake.nix` edit, syntax-check with `nix-instantiate --parse flake.nix` before evaluating. Pitfall learned the hard way: `//` on its own line after a closing `}` parses as the attrset merge operator, not a comment — keep explanatory comments inside the record.
- In flake `outputs`, `nixpkgs` is the flake **input**, not an instantiated pkgs — use `nixpkgs.legacyPackages.<system>` for `runCommand`/`mkDerivation`. Also: `runCommandNoCC` no longer exists in current nixpkgs (use `runCommand`).
- **This flake has no `packages` output.** Self-maintained packages under `modules/` are wired via `pkgs.callPackage` inside home-manager, not exposed as flake attrs — `nix build .#packages.x86_64-linux.<name>` fails. Build one standalone against the flake's own pinned nixpkgs:
  `nix build --impure --no-link --print-build-logs --expr 'let flake = builtins.getFlake (toString ./.); pkgs = flake.inputs.nixpkgs.legacyPackages.x86_64-linux; in pkgs.callPackage ./modules/<name>/<file>.nix { }'`.
  The `nix hash to-sri` subcommand is deprecated — use `nix hash convert`.
- `nixpkgs.follows = "nixpkgs"` on an input is only valid if that input's own flake declares a `nixpkgs` input — verify against the upstream flake.nix before adding it. After adding/removing any `follows`, refresh the lock: `nix flake lock --update-input <name>` (one call per changed input), then re-eval.
- **Inspecting a pinned flake input's source**: HM program options (e.g.
  `programs.zed-editor`) are NOT visible under
  `nixosConfigurations.king.options` — they live in the home-manager input's
  module source. Get its store path with
  `nix eval --raw --impure --expr '(builtins.getFlake
  "/home/zachary/nix-config").inputs.<input>.outPath'` and grep inside
  (`rg -n '<option>' $PATH/modules/programs/<name>.nix`).
  `builtins.readFile` directly on `f.outputs.<attr>` fails (outputs aren't
  file paths); for GitHub-hosted inputs, reading the raw file (searxng
  `web_url_read` on raw.githubusercontent.com) works too.
- **Inspecting a home-manager option value**: HM user options live at
  `nixosConfigurations.king.config.home-manager.users.<name>.<option-path>` — `users.<name>`
  IS the user's HM config directly; there is no nested `.config` attr (that path evals as
  "does not provide attribute"). Extract a pure-data subtree with
  `nix eval --raw '.#<path>' --apply 'x: builtins.toJSON x'`: plain `--json` fails on
  function-bearing subtrees ("cannot convert a function to JSON"), and `--apply` without
  `--raw` prints the JSON backslash-escaped.
- **Nix ignores a dependency's own flake.lock.** A third-party input that builds inside its own repo may fail here against current nixpkgs (example: shed's `rusqlite` bundled sqlite → `rust-lld: unable to find -lsqlite3` under today's toolchain). Fix: read the dep's pinned rev (`jq -r '.nodes.nixpkgs.locked.rev' /path/to/dep/flake.lock`), prove it builds standalone (`nix build --override-input nixpkgs github:nixos/nixpkgs/<rev> github:<owner>/<dep>`), then pin explicitly in flake.nix: `inputs.<dep>.inputs.nixpkgs.url = "github:nixos/nixpkgs/<rev>"`. Don't try to fix the dep's build against new nixpkgs first.

## Reviving archived/removed config

This repo's pattern for retiring config is **move to `archive/`, not
`rm`** (current examples: exiled-exchange, scalpel; hermes was archived and later
revived — commit 668e45a). Revival procedure:

1. Find the retiring commit: `git log --all --oneline --diff-filter=D
-- '*<name>*'` catches deletions, but a move-to-archive shows as a
   *rename* — use `git log --all --oneline -- '*<name>*'` (no filter)
   and `git show <c> --stat=250` (wide stat shows `{old => new}` paths).
   Check `ls archive/` first — the config may still be there intact.
2. `git mv archive/<name> <original-path>` — keeps history as a rename;
   the flake's git-snapshot imports then see the files tracked.
3. Re-wire every removal point, reading the retiring commit's diff for
   the exact lines (`git show <c> -- flake.nix hosts/ ...`): flake input
   in `flake.nix`, HM import (`home-manager/<host>/default.nix`), and in
   `hosts/default.nix` the user's `imports` module, the overlay, and any
   `nixosModules` entry.
4. Regenerate pruned lock entries: `nix flake lock --update-input
   <name>`, then the eval smoke test.
5. Post-revival checks: service `enable = true` (not left dormant),
   required agenix secrets still declared (`hosts/<host>/secrets/
   default.nix` + `secrets/*.age` on disk — `/run/agenix/` itself is not
   listable without root), and grep for stale references to the old
   path (`rg -n 'archive/<name>'`) — comments/docs still point at
   `archive/` until fixed.

Pitfall: the retiring commit's diff shows the file as it was *then* —
anchor edits on the **current** file content (re-read or `rg -n` first),
surrounding lines often moved since.

**Undoing a revival** (user changed their mind) — three traps learned the
hard way:

1. The revival may have been **committed by the user mid-session** — check
   `git log -1 --stat` before assuming the tree is uncommitted; a "clean
   revert" against HEAD then silently restores the revived state.
2. `git checkout -- <paths>` restores from the **index**, not HEAD —
   `git mv` renames stay staged, so the checkout is a no-op for them.
   To really revert: `git restore --source=HEAD --staged --worktree
   <paths>` (or hand-edit each wiring point back).
3. Undo with reverse `git mv` (back to `archive/`) + edit-out of every
   wiring point, `nix flake lock --update-input` for removed inputs, then
   the eval smoke test. Leave the undo **uncommitted** for user review.

## Retiring config to archive/

Mirror of the revive procedure, proven on exiled-exchange + scalpel (Dec 2026):

1. `git mv modules/<name> archive/<name>` — history preserved as a rename.
   Move the module's pi skill too (e.g. to `archive/<name>/pi-skill/`).
2. Unwire every reference — find them with
   `rg -n '<name>' --glob '!archive/**'`: the `modules/default.nix` registry
   entry, `callPackage` lines in the host file (e.g.
   `hosts/king/gaming/default.nix`), the `modules/update.py` MODULES dict +
   docstring, README/INDEX lines, and examples in other skills.
3. Eval smoke test, then commit. **`archive/` is gitignored** — a plain
   `git add archive/` fails ("paths are ignored"); the `git mv` renames are
   already staged, so just `git add` the *modified* files (use `-f` only for
   genuinely new files under `archive/`).
4. A pi skill's `~/.agents/skills/<name>` symlink dangles until the
   next `./rebuild.sh` (the pi skills module `readDir`s the tree) — it disappears
   on its own; don't hand-fix the live dir. Hermes skills (`~/.hermes/skills/`)
   are manual copies — delete the Hermes copy when archiving.

## Rebuilds

- Agent entrypoint (rootless — no sudo needed): `agent-nix-rebuild <build|dry-build>`
  (on PATH; plain `nix build` of the system toplevel + nvd diff, nothing activated)
  - `build`, `dry-build` are inert validation — no activation
  - `test`/`dry-activate` need root — in NoNewPrivs sessions (Hermes desktop: the
    setuid sudo wrapper cannot escalate) these are human-only; hand them to the
    user (`nixos-rebuild <cmd> --flake ~/nix-config`), never attempt. Details: skill `nix-verify`.
- `plasma-update.sh` (shed; alias `upplasma`) regenerates
  `home-manager/king/plasma/plasma-manager.nix` by dumping live Plasma config
  via `rc2nix`. **King runs COSMIC** — `~/.config` has no Plasma files, so
  the dump yields an empty skeleton and a big phantom diff. Pre-existing
  environmental fact, not a script bug; only meaningful if `desktop = "plasma"`
  is re-selected. When a ported/regeneration script produces suspicious output,
  run the upstream tool directly first to tell port bugs from environment
  causes before debugging the script.
- Human activation: `./rebuild.sh` (`nrs` = switch, `nrt` = test, `nrb` = boot)
  — activation stays human-only; the agent never runs it. On success it prompts for a commit
  message, then runs `git add . && git commit && git push` — check `git status` before
  recommending it: unrelated churn (exclusion list below) rides along in that commit; commit
  or stash it first.
- Commits: the git-commit-nudge flow authorizes the agent to stage the relevant
  files, commit with a descriptive one-line message (no body), and push — exclude
  machine-generated churn (`desktop-envs/cosmic/cosmic-ctl-back/cosmic-settings.json`,
  `.pi/` bg-job logs). Commit-flow skills live in the pi tree, not installed here:
  `home-manager/king/pi/skills/pi/generate-git-commit` and
  `home-manager/king/pi/skills/nix/git-signing-hang` (kill+report on a
  GPG-pinentry hang; never `--no-gpg-sign`).

## Conventions

- **Config placement**: new host settings go in the matching `hosts/king/<area>/`
  directory — hardware-specific daemons (fwupd, lact) in `hardware/`, nix hygiene
  (gc, auto-optimise-store, nix CLI tools like nom) in `nix/`, general daemons
  (earlyoom, opensnitch) in `services/`. Kernel history: the CachyOS kernel flake
  was removed 2026-12-07 — king runs mainline `linuxPackages_latest` (design doc
  `docs/designs/2026-12-07-remove-cachyos-kernel-flake-design.md`); sched-ext/scx
  scheduling is not used on king (user confirmation, 2026-12-08), so don't propose
  scheduler-tuning changes. system76-scheduler remains dropped.
  Before wiring a batch
  of new settings, present a placement plan (target file per change) for
  sign-off — the user wants the tree organized and may relocate items.
- **hermes-agent config is declarative**: `services.hermes-agent.settings` in
  `home-manager/king/hermes/default.nix` (freeform attrset; dotted paths like
  `agent.disabled_toolsets` are fine). At activation the module deep-merges these keys into
  `~/.hermes/config.yaml` — Nix keys win, runtime keys the nix block never declares are
  preserved — and hermes runs in managed mode (`.managed` marker), refusing to write the file
  itself. Never hand-edit the live file. Deep-merge recurses only into dicts: a list nix declares (`plugins.enabled`, …) REPLACES the on-disk list wholesale, never appends — declared lists are re-asserted over desktop-app runtime toggles at every activation. Full key schema: the vendored
  `home-manager/king/hermes/docs/hermes-yaml-reference.yml` — consult it before guessing key
  names (it documents e.g. per-model `agent.reasoning_overrides`). Settings whose keys contain
  dots (`reasoning_overrides` entries) have no `hermes config set` CLI support — the
  declarative block is the only path. Merge behavior can be verified without activating: run
  the store's `hermes-config-merge` script (built alongside the generation) over a temp copy of
  the live `~/.hermes/config.yaml` + the built `hermes-config.yaml` JSON. Find that built JSON by content — `rg -l '<new-key>' /nix/store/*-hermes-config.yaml` — every store path carries an epoch mtime, so `ls -t` finds stale files.
- **hermesHomeFiles vs home.file for HERMES_HOME files**: `hermesHomeFiles` keys are paths
  relative to `$HERMES_HOME` (the module creates subdirectories); use path literals for repo
  files (`"SOUL.md" = ./docs/SOUL.md`). **String values are written as literal file content** —
  passing an interpolated store path as a string installs a junk file whose content is the path
  text, not the file. Install files from store derivations (generated skills, etc.) with
  `home.file."<path-under-HERMES_HOME>".source = "<store path>"`, and verify by reading the
  installed file back at its target path — an eval/build pass does not catch a wrong install
  location.
- **Hand-written systemd units — check for an official NixOS option first**
  (user correction: asked to verify a module option existed before
  re-rolling a hand-written unit; `services.scx-loader` did). Query options
  via the nixos MCP tools (`mcp__nixos__*`; pi-tree skill `nix/mcp-nixos`) or the
  option manual before writing a custom `systemd.services.*` entry.
- **Hand-written systemd units**: unit directives live under `serviceConfig`
  (`ConditionPathExists`, `Restart`, …) — there is no top-level
  `conditionPathExists` option; the eval error just says "Did you mean
  …confinement/conflicts/unitConfig". Kernel-feature services should gate on
  the sysfs path they need (`ConditionPathExists=/sys/...`) so they skip
  cleanly on kernels lacking the feature instead of flapping. **A dry-build cannot catch
  a wrong `ExecStart` binary name** — verify the binary exists in the package
  (`nix eval` the store path + `ls bin/`, or grep the built package) and
  confirm with `systemctl is-active <unit>` after activation.
- **NixOS systemd facts** (verified against pinned nixpkgs + `man systemd.service`, Dec 2026):
  list options like `systemd.services.<name>.after` **merge** — your addition does not
  clobber the module's defaults (check with
  `nix eval --json '.#nixosConfigurations.king.config.systemd.services.<name>.after'`).
  `postStop` maps to `ExecStopPost`, which fires **even when ExecStart fails** — a reliable
  cleanup path (e.g. restart a stopped service after a failed backup). When eval shows
  `preStart`/`postRun` referencing `…-backupPrepareCommand`-style store paths, those are
  wrapped scripts that don't exist on disk until built — eval the option value itself
  (e.g. `services.restic.backups.<host>.backupPrepareCommand`) to inspect the content.
- **Don't verify systemd behavior by running it from an agent session**: `systemd-run`
  transient units fail with polkit "Access denied … interactive authentication", and
  `/bin/false` doesn't exist (immutable store; `command -v false` returns the shell
  builtin, not a path). Authoritative fallback: `man systemd.service` and reading the
  module source at the pinned nixpkgs path (see "Inspecting a pinned flake input's source").
- **restic backup**: `hosts/king/services/restic.nix` (imported by `services/default.nix`)
  backs up `/var/lib/ai-memory` + `~/Desktop/All` daily to the TrueNAS NFS mount
  `/mnt/nfs`; unit is `restic-backups-king` (module names the service
  **plural** `restic-backups-<host>`), timer 03:30 + Persistent + RandomizedDelay.
  restic runs as **root** by default — that's why it can read root-owned StateDirectories.
  `restic forget` supports hourly/daily/weekly/monthly/yearly only — **no half-yearly
  tier**.
- Shell: **shed** is the unified shell — both users' login shells (`getent passwd zachary`/`queen` → `pkgs.shed`) and all repo scripting (`#!/usr/bin/env shed`); xonsh is fully removed, and don't introduce fish either. **shed** (`github:km-clay/shed`, a POSIX shell with modal editor, SQLite history): flake input (nixpkgs pinned — see follows section) + overlay + NixOS/HM modules, user config in `home-manager/common/configs/shed/default.nix`. shed pitfall: `defer` + piped command substitutions panics or silently corrupts in 0.49.1 — use `trap ... EXIT` (pi-tree skill `shell-scripting` at `home-manager/king/pi/skills/code/shell-scripting`, pitfall 20).
- **Docs: describe, don't count.** Hardcoded counts in README/INDEX drift as
  soon as the tree changes (observed: a README module count was already wrong
  against its own registry). When a count is stale, delete the count rather
  than maintaining it.
- Secrets via ragenix: read from `/run/agenix/<name>`, never commit values, never print secret contents into the transcript.
- **Creating a new agenix secret** (procedure proven for `restic_backup_password`, Dec 2026; LAN-exposure variant Dec 2026):
  `age` accepts SSH ed25519 public keys as recipients (`age -r <pub1> -r <pub2> -o out.age` via stdin; there is no standalone `rage` binary — `ragenix` only does `--edit`/`--rekey`). Generate → pipe directly into
  `age -r <zachary-pubkey> -r <king-pubkey>` (plaintext never printed, never hits disk unencrypted — king is btrfs so `shred`/`rm` don't reliably zero blocks; stdin piping avoids the temp file entirely).
  Validate the encrypt→decrypt roundtrip with a throwaway dummy string first. Verify structurally only: valid `age-encryption.org/v1` header + exactly the expected
  recipient-stanza count. Then prove decryptability with a round-trip through the identity
  key, printing only the decrypted byte/char count — for multi-file consistency, compare
  `sha256sum` of the decrypted payloads and print MATCH/DIFFER, never the value.
  Declare in `secrets/secrets.nix` AND
  `hosts/king/secrets/default.nix` (`file = ../../../secrets/<name>.age` + owner/mode);
  new `.age` files need `git add -N` or flake eval fails with an "add -N" hint — and check
  `git check-ignore secrets/<name>.age` is empty first. If a bash command containing `KEY=*** /run/agenix/…)` suddenly fails with `syntax error near unexpected token ')'`, the harness masked the `VAR=$(cat …)` assignment in the command itself — restructure to use `$(cat …)` inline (e.g. directly in a curl header) instead of a variable assignment.
- **Secret masking is nondeterministic and hits generation too** (`TOKEN=*** got rewritten to `TOKEN=*** same `)` syntax error; a moment later the identical construction in a probe survived). Don't fight it with a live secret: **offer the user a copy-pasteable snippet to run in their own shell** (users often volunteer — accepting is the clean division of labor), and wire up all token-independent config (declarations, service/firewall/symlink edits reference only secret *names*) in parallel, then validate once the `.age` files exist. Path-literal `.age` references fail eval/parse until the files exist — `nix-instantiate --parse` each edited file as an early syntax check, deferring files that reference the missing secrets.
- **Don't commit config that references secret files that don't exist yet** — a commit whose agenix declaration points at a missing `.age` path is a broken build for every checkout. Hold the commit (and resist the commit nudge) until the files exist and eval passes.
- The store `sudo` binary is broken (the immutable store can't permit setuid); use the setuid wrapper `/run/wrappers/bin/sudo` — but in NoNewPrivs sessions (Hermes desktop) sudo cannot escalate at all: use rootless `agent-nix-rebuild build` and hand root work to the user (skill `nix-verify`).
- NixOS store hashes are easiest to find by attempting a build and using the hash in the build log.
- **Searching `/nix/store`:** for store paths by name, use **fd** (`fd -H 'pattern' /nix/store`) — sub-second to ~9s wall, always current. For the inverse — which package provides a file path (`nix-locate 'bin/foo'`) — use **nix-locate**: its DB is **prebuilt via the `nix-index-database` flake input** (weekly upstream; NixOS module wired in `hosts/default.nix`, overriding `programs.nix-index.package`), so it works out of the box. Two caveats: (1) the prebuilt DB indexes **nixpkgs packages only** — self-maintained/overlay packages (pi-web, shed, …) have store paths it doesn't know; use `fd` for those. (2) Refresh with `nix flake update nix-index-database` when you want fresher coverage. **Don't** try to build the DB locally with `nix-index` — it's broken on this box (nix-verify skill has details). Both tools are *path* searches, not content.

## Reviewing & managing skills (self-improvement)

The post-turn self-improvement review fork inherits this repo's SOUL.md and
may want to save or update skills. Rules it (and you) must follow:

- **Repo-managed skills are READ-ONLY.** Skills under
  `home-manager/king/hermes/skills/` load via `skills.external_dirs`
  (store-pinned, read-only). `skill_manage` patches against them fail —
  never edit them in place. A skill improvement is a repo change: edit the
  SKILL.md, keep `INDEX.md` current, commit; the user activates.
- **Runtime skill changes are approval-gated.** `skills.write_approval`
  stages every `skill_manage` mutation — foreground turns and the review
  fork alike — behind `/skills pending` → `/skills diff <id>` →
  `/skills approve|reject <id>`. Nothing applies silently; don't route
  around the gate.
- **Don't shadow repo skills.** A profile-local copy in `~/.hermes/skills/`
  that duplicates a repo skill can mask repo edits. Keep one source of
  truth: the repo. To add a skill, create
  `home-manager/king/hermes/skills/<name>/SKILL.md` (dir with SKILL.md =
  skill; dir without = category) — it loads via `external_dirs` after a
  rebuild.
- **Generated skills are build artifacts.** `ai-memory-*` skills are
  installed by `ai-memory.nix` from the flake input — never hand-edit the
  installed copy; change the input or the generation.

## Validation

Validate config changes with rootless `agent-nix-rebuild build` (full toplevel closure + nvd diff; no sudo needed), starting with the eval smoke test. `test`/`dry-activate` need root — in NoNewPrivs sessions (Hermes desktop) they are human-only; hand them to the user. Decision table: skill `nix-verify`.

## Large refactors (draft-first)

For repo-wide restructuring (flake inputs, host layout):
1. Write drafts to `~/nix-config/draft/` — originals untouched until the user approves.
2. `git add -N draft/...` then `nix-instantiate --parse <file>` for a syntax check on each draft (untracked files are invisible to flake eval otherwise).
3. Before swapping in, re-check `git status`/`git log`: the user may have committed changes to the originals since you drafted (a stale draft would silently revert them). If the tree moved, regenerate the draft from the new HEAD before `cp`-ing.
4. Swap in (`cp`), refresh `flake.lock` for any input changes, delete `draft/` (`git reset -- draft && rm -rf draft`).
5. Verify with rootless `agent-nix-rebuild build` + the eval smoke test; in root-capable sessions `sudo /etc/agent-nix-rebuild dry-activate` adds the "would change" list — report it to the user. In NoNewPrivs sessions, hand dry-activate to the user.

Same pattern for doc rewrites (e.g. `AGENTS.md`): draft the new version as a separate file (`new_agents.md`, `git add -N`'d), show the user `delta AGENTS.md new_agents.md` hunks, and swap in only after the user picks hunks — the user compares directly and may reject individual changes.
