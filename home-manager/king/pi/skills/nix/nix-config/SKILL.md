---
name: nix-config
description: "Use when editing the nix-config flake: flake.nix inputs, host registry, adding a host, flake refactor, 'flake check', 'nixpkgs.follows', lock update, reviving archived/removed config, retiring/archiving modules. Trigger signals: 'add a host', 'flake inputs', 'restructure flake', 'eval check', 'revive my deleted config', 'from git history', 'archive/', 'archive this module', 'retire module', 'move to archive'"
---

# nix-config repo workflow

## When to Use

Any time you edit, debug, or validate anything under `~/nix-config` — the repo layout, rebuilds, secrets, shell conventions.

Personal flake monorepo at `~/nix-config`.

**Nix:** this box runs **Nix** as its Nix implementation. Every `nix`/`nix-*` command on this system resolves to Nix (`nix eval`, `nix build`, `nix hash path`, `nix-prefetch-url`…). `nixos-rebuild` (nixos-rebuild-ng) is unchanged.

## Layout

- `flake.nix` — inputs (grouped by role, each with `nixpkgs.follows` where upstream carries a nixpkgs input) + `nixosConfigurations = hosts`. Deliberately **no `checks` output**: this Nix fork's `derivationStrict` validates embedded store paths, so a check embedding a toplevel drvPath fails whenever the config is newer than the last build ("path ... is not valid").
- `hosts/default.nix` — the flake's entry factory: `mkHost` + a `hosts` registry attrset (one entry per machine). Adding a machine = one registry entry + `hosts/<hostname>/`; an eval-time assert fails if the dir is missing/untracked. Don't preemptively split `mkHost` into its own file — wait until host #2 exists (trigger-based refactor).
- `hosts/king/` — NixOS system config for `king` (NixOS x86_64-linux)
- `home-manager/king/` — user (home-manager) config
- `modules/` + `overlays/` — shared modules/overlays; self-maintained packages live in `modules/`
- `secrets/` — ragenix (agenix-compatible) encrypted secrets
- `rebuild.nu` — human activation entrypoint (nushell)

## Eval smoke test & follows

- Fast eval smoke test for minor edits (~9 s, pure eval) — agents run it
  through nix-agent MCP (skill `nix-agent`):
  `eval_config("system.build.toplevel.drvPath")`. Catches syntax, imports,
  option-name/type errors without building (NOT build-time failures). The raw
  shell form `nix eval --raw .#nixosConfigurations.king.config.system.build.toplevel.drvPath`
  is the human/rootless fallback only — do not shell out to `nix eval` when
  the nix-agent tool covers it. **Never plain `nix flake check` on this box**:
  its build phase queues unrelated closures (observed: 67 GiB fetch plan for a
  trivial check). Details: skill `nix-agent` + ai-memory page
  `notes/king-nix-rebuild-quirks`.
- After every `flake.nix` edit, syntax-check with `nix-instantiate --parse flake.nix` before evaluating. Pitfall learned the hard way: `//` on its own line after a closing `}` parses as the attrset merge operator, not a comment — keep explanatory comments inside the record.
- In flake `outputs`, `nixpkgs` is the flake **input**, not an instantiated pkgs — use `nixpkgs.legacyPackages.<system>` for `runCommand`/`mkDerivation`. Also: `runCommandNoCC` no longer exists in current nixpkgs (use `runCommand`).
- **This flake has no `packages` output.** Self-maintained packages under `modules/` are wired via `pkgs.callPackage` inside home-manager, not exposed as flake attrs — `nix build .#packages.x86_64-linux.<name>` fails. Build one standalone against the flake's own pinned nixpkgs:
  `nix build --impure --no-link --print-build-logs --expr 'let flake = builtins.getFlake (toString ./.); pkgs = flake.inputs.nixpkgs.legacyPackages.x86_64-linux; in pkgs.callPackage ./modules/<name>/<file>.nix { }'`.
  The `nix hash to-sri` subcommand is deprecated — use `nix hash convert`.
- **Python derivations can't take `buildPythonPackage` directly**: a plain
  `pkgs.callPackage` only auto-injects top-level `pkgs` attrs, and
  `buildPythonPackage`/`setuptools` live in `python3Packages` — declaring them
  as function args fails with `callPackageWith: Function called without
  required argument "buildPythonPackage"`. Declare
  `{ lib, python3Packages }` and `inherit (python3Packages) buildPythonPackage
  setuptools;` (example: `archive/xonsh/modules/engine-autosuggest/default.nix`,
  modeled on nixpkgs `pkgs/by-name/xo/xonsh/xontribs/*`).
- `nixpkgs.follows = "nixpkgs"` on an input is only valid if that input's own flake declares a `nixpkgs` input — verify against the upstream flake.nix before adding it. After adding/removing any `follows`, refresh the lock: `nix flake lock --update-input <name>` (one call per changed input), then re-eval. **Pin inputs to upstream release tags, not raw commits** (user preference, Dec 2026); check tags with `git ls-remote --tags <url>` — the list is lexicographic, so `tail` shows `v2026.9.5` *after* `v2026.12.3`: grep the exact tag or `sort -V` before concluding one doesn't exist. An
  **annotated** tag prints TWO `git ls-remote` lines — the tag-object hash
  (`refs/tags/vX.Y.Z`) and the peeled commit (`refs/tags/vX.Y.Z^{}`);
  nix pins a tag input to the **peeled commit** (observed: hermes-agent
  v1.0.2 → `750c82d8`, the `^{}` rev, not tag object `1b2bfa83`) — that is
  correct resolution, not eval-cache staleness; verify tag pins against the
  `^{}` line.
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
- **Nix ignores a dependency's own flake.lock.** A third-party input that builds inside its own repo may fail here against current nixpkgs (example: shed's `rusqlite` bundled sqlite → `rust-lld: unable to find -lsqlite3` under today's toolchain). Fix: read the dep's pinned rev (`jq -r '.nodes.nixpkgs.locked.rev' /path/to/dep/flake.lock`), prove it builds standalone (`nix build --override-input nixpkgs github:nixos/nixpkgs/<rev> github:<owner>/<dep>`), then pin explicitly in flake.nix: `inputs.<dep>.inputs.nixpkgs.url = "github:nixos/nixpkgs/<rev>"`. Don't try to fix the dep's build against new nixpkgs first.
- **Branch-ref inputs resolve against the eval-cache, not live GitHub** (this box: nix 2.35, `eval-cache = true`). `nix flake lock --update-input <name>` re-locks a subtree against the cached branch→rev mapping — observed (Dec 2026): after pruning the subtree from the lock and re-resolving fresh, `nixos-unstable` still returned the October rev while GitHub reported Dec 6. Consequence: an unpinned dep subtree whose cached revs are last-known-good builds byte-identically here (toplevel drvPath matches the pinned variant — the pins look redundant), but a fresh clone or cache expiry resolves to *today's* upstream, where the build can break. To test what fresh resolution really gives, compare against `git ls-remote <url>`; prune+re-add only proves the cache serves. State that residual risk whenever recommending unpinned inputs.

## Reviving archived/removed config

This repo's pattern for retiring config is **move to `archive/`, not
`rm`** (e.g. scalpel → `archive/scalpel`). Revival procedure:

1. Find the retiring commit: `git log --all --oneline --diff-filter=D
-- '*<name>*'` catches deletions, but a move-to-archive shows as a
   *rename* — use `git log --all --oneline -- '*<name>*'` (no filter)
   and `git show <c> --stat=250` (wide stat shows `{old => new}` paths).
   Check `ls archive/` first — the config may still be there intact.
   A later revival may **re-add the file fresh** instead of renaming it
   back — `git log --follow` then shows only the pre-deletion history and
   contradicts the working tree; settle current state first with
   `git ls-files <path>` + `ls` (modules/rtk, Dec 2026). If the config was
   `rm`'d rather than archived (Dec 2026), restore
   the tree from the commit *before* removal:
   `git checkout <removal-commit>^ -- <paths>` (restores and stages the
   files), then rewire per step 3. Removals are often **staged across
   several commits** (openclaw, Dec 2026: main config in `0f3ab9df`,
   secret+skill purge in `4c4e88a4`) — map every removed path across ALL
   removal commits (`git show <c> --stat` each) and restore each path
   from its OWN `<removal-commit>^`, not one rev.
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

**Reviving a REMOVED flake input** (not just an archived module): don't
restore the old URL verbatim — if it was a bare branch ref, pin it to a
release tag whose **peeled commit equals the old lock's rev**: recover the
rev with `git show <removal-commit>^:flake.lock | jq -r
'.nodes.<input>.locked.rev'`, then find the tag via `git ls-remote <url>
'refs/tags/<tag>^{}'` (shed v0.49.3 → `38330649`, Dec 2026 — the tag pin
reproduced the exact prior tree, narHash included). Same-window pattern
for ported scripts: restore the pre-port ancestor with `git show
<port-commit>^:<script>`, but first prove the ported file saw no changes
(`git log <port-commit>..HEAD -- <ported-file>` empty = no drift to lose).

**Drift pre-check (build-time generators)**: if the config generates files
at build time from a flake-input CLI (e.g. ai-memory `install-hooks --agent
<name>`), verify before rewiring that (a) the locked input's store path is
the binary the running service uses (`nix eval` the input's outPath vs
`ps aux`) — a package attr's outPath may be a **directory** (ai-memory's
default package: the CLI is `<outPath>/bin/ai-memory`); `ls` the evaluated
outPath before running it — executing it directly fails `Is a directory`
(rc 126; observed Dec 2026) — and (b) the generator's current output still
matches what the module expects — run the locked generator binary in a
scratch HOME (e.g. `HOME=/tmp/agents/<name>-drift ai-memory setup --yes
--agent <name> --no-service`) and diff its generated file list against the
module's `cp`/imports. The tokenless
scratch dir logs an expected 401 "Unauthorized" from the memory self-check
while generation completes normally — not drift (proven Dec 2026: the
locked ai-memory 3.7.4 still emitted all skills the module expected).
Upstream CLIs change output between versions; the module then
fails at *build* time, not eval (proven Dec 2026).

Pitfall: the retiring commit's diff shows the file as it was *then* —
anchor edits on the **current** file content (re-read or `rg -n` first),
surrounding lines often moved since.

Pitfall: a purge can leave **orphaned fragments** — openclaw's `0f3ab9df`
removed the :18789 firewall rule but left its comment, so the current file
looked half-wired. Don't trust any single commit's diff or the current file
alone for wiring state: reconstruct each piece from the commit that
introduced it (`git show 99caa900 -- hosts/king/network/default.nix` for
the rule) and restore comment and rule together.

Pitfall: things purged **after** the removal commit stay purged — a revival
restores the subject config, not independently-removed dependencies
(openclaw's revived MCP fleet referenced nix-agent, purged system-wide
later in `b65d962e`; user correction: "Nix-agent should stay removed").
For every module/binary the revived config references, check it still
exists in the current tree (`git log --oneline -- <dep-path>`); drop dead
entries and delete any purged tool's files from the revived bundle (its
skill dir). Snapshot bundles carry stale operational instructions —
scrub what points at removed tools, report the rest as known drift, and
don't half-modernize a snapshot.

Pitfall: a restored `.age` may be sealed to a **rotated host key** (host
keys rotate; a purge-era secret predates the current one — the openclaw
token was one rotation behind: still decryptable via the identity key,
but repo convention rekeys on rotation). Detect by comparing recipient
stanzas (public info) against a known-current `.age`: the armored body is
ONE continuous base64 stream — no in-file blank line between header and
payload — so base64-decode the whole body first; the decoded stream's
first `->` line is the stanza header, whose real layout is
`-> ssh-ed25519 <field3> <field4>`: field3 is CONSTANT across every file
sealed to the same recipient set, field4 is a per-file random value —
neither field is a public-key blob, so `ssh-keygen -lf` cannot fingerprint
them (an older recipe — take field 2, base64-decode, `ssh-keygen -lf` —
fails with decode errors on every file; observed Dec 2026). Detection that
works: field3 identical across the restored file and all current `.age`
files ⇒ same recipient set ⇒ no rotation, no rekey; differing ⇒ rotated ⇒
rekey below. Then prove decryptability with the identity-key roundtrip
(print byte counts only) and tie the identity key to the declared repo
key: `ssh-keygen -lf ~/.ssh/id_ed25519.pub` fingerprint must equal the
fingerprint of the `secrets/secrets.nix` pubkey string. Fix, plaintext
never touching
disk: stdin-pipe `age -d -i ~/.ssh/id_ed25519 old.age | age --armor -r
<current recipients> -o /tmp/…/new.age` (the passphrase-free identity key
still decrypts across the rotation; current recipients come from
`secrets/secrets.nix`'s key set / another current `.age`). Verify with a
roundtrip: `sha256sum` of both decryptions, print MATCH/DIFFER only.
Always `--armor` — plain `age -o` writes binary while the repo convention
is armored PEM. Then move into place and `git add`.

Pitfall: the archived module may declare secrets/symlinks the **current tree
has since taken ownership of** — reviving both declarations collides (Dec
2026 revival: the archived `ai-memory.nix` declared the singular
ai-memory `auth-token` symlink that `pi/ai-memory/default.nix` now owns; the archived
module kept only the plural `auth-tokens/default` decl + a cross-reference
comment — one declaration site, both agents share the key).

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

Mirror of the revive procedure, proven on exiled-exchange, scalpel, and dropshade (Dec 2026):

1. `git mv modules/<name> archive/<name>` — history preserved as a rename
   (system modules live under `archive/system/`, e.g. dropshade). Move the
   module's pi skill too (e.g. to `archive/<name>/pi-skill/`), and any
   desktop-envs/DE config slice with it — nest it under the archive dir and
   unwire the DE's `home.nix` (dropshade's COSMIC config went to
   `archive/system/dropshade/cosmic-config/`).
2. Unwire every reference — find them with
   `rg -n '<name>' --glob '!archive/**'`: the `modules/default.nix` registry
   entry, `callPackage` lines in the host file (e.g.
   `hosts/king/gaming/default.nix`), README/INDEX lines, and examples in
   other skills.
3. Eval smoke test, then commit. **`archive/` is gitignored** — `git add`
   on ANY path under it exits 1 ("paths are ignored") *even for a tracked,
   modified file*, yet still stages that file's change (git 2.56, observed
   Dec 2026): the exit-1 kills `&&` chains while the index is already
   updated, so a "failed" add can silently land in the next commit. Use
   `git add -f` for archive/ paths (`git mv` renames stage fine without
   it); after any exit-1 add, run `git status` before retrying. `git add -f`
   on a *directory* also stages generated artifacts git would otherwise
   ignore (`__pycache__/*.pyc` staged that way, Dec 2026) — review staged
   paths before committing.
4. An archived skill's `~/.pi/agent/skills/<name>` symlink dangles until the
   next `./rebuild.nu` (the skills module `readDir`s the tree) — it disappears
   on its own; don't hand-fix the live dir.
5. After activation, confirm removal: `command -v <name>` is empty and HM
   deleted the stale `~/.config/<name>` store symlinks (dropshade verified
   Dec 2026 — no manual cleanup needed).

## Purging archived config (user says "remove it all")

Escalation when the user later asks for a full purge of an archived module
— secrets, comments, home-dir user data (proven Dec 2026):

1. Back up first even for an explicit "all of it": `tar czf
   /tmp/agents/<name>-purge-backup.tar.gz` of the home-dir data
   (`~/.<name>`, `~/.config/<Name>`, `~/.local/state/<name>`). /tmp is
   scratch space (systemd-tmpfiles sweeps it after 1d) — insurance, not storage.
2. Stop leftovers before deleting: a dead app can leave its systemd user
   slice loaded with no processes (`systemctl --user list-units --all |
   rg -i <name>` → `systemctl --user stop <slice>`). `rm -rf` may refuse
   read-only files some agent data dirs ship — `chmod -R u+rwX <dir>` and
   retry.
3. Repo: `git rm -r archive/<name>` (gitignore doesn't block `git rm` on
   tracked files). Remove the secret end-to-end: `secrets/<name>.age` +
   its entry in `secrets/secrets.nix` + the declaration in
   `hosts/<host>/secrets/default.nix`. Dropping a `.age` changes the
closure — eval smoke test after.
4. Scrub prose, not just code: comments in surviving modules, README/INDEX
   lines, and *examples inside other skills* — rewrite the example around
   a surviving name rather than deleting the point (rewrite the retired
   name's example around a surviving one).
   Keep factual rationale that outlives the name
   (a firewall comment naming the retired agent survives as "her agent
   harnesses").
5. Eval smoke test + commit. Repo removal lands on the live system only
   at the next `./rebuild.nu`.

## Rebuilds

- Agent verify + apply via the nix-agent MCP server (skill `nix-agent`);
  the eval smoke runs there as `eval_config`, not raw `nix eval`.
  Human entrypoint stays `./rebuild.nu`.
  - `plasma-update.xsh` (archived 2026-12-12 at `archive/xonsh/scripts/`) regenerates
  `home-manager/king/plasma/plasma-manager.nix` by dumping live Plasma config
  via `rc2nix`. **King runs COSMIC** — `~/.config` has no Plasma files, so
  the dump yields an empty skeleton and a big phantom diff. Pre-existing
  environmental fact, not a script bug; only meaningful if `desktop = "plasma"`
  is re-selected. When a ported/regeneration script produces suspicious output,
  run the upstream tool directly first to tell port bugs from environment
  causes before debugging the script.
- Human entrypoint: `./rebuild.nu` (`nrs` = switch, `nrt` = test, `nrb` = boot).
- Commits: the commit nudge (self-review extension's gate 2) authorizes the agent to stage the relevant
  files, commit with a descriptive one-line message (no body), and push — exclude
  machine-generated churn (`.pi/` bg-job logs; the COSMIC settings snapshot now
  lives outside the repo at `~/Desktop/All/Cosmic-Settings/`). On a
  GPG-pinentry/signing hang: kill+report, never
  `--no-gpg-sign` (diagnosis: ai-memory page `procedures/git-signing-hang.md`).

## Conventions

- **Config placement**: new host settings go in the matching `hosts/king/<area>/`
  directory — hardware-specific daemons (fwupd, lact) in `hardware/`, nix hygiene
  (gc, auto-optimise-store, nix CLI tools like nom) in `nix/`, general daemons
  (earlyoom, opensnitch) in `services/`. system76-scheduler was dropped —
  CachyOS kernel ships its own scheduler tuning (scx-bpfland/sched-ext was
  tried and removed: king's CachyOS zen4 build does NOT expose
  `/sys/kernel/sched_ext` despite `CONFIG_SCHED_CLASS_EXT=y`, dmesg silent;
  if a sched-ext kernel ever lands, use the nixpkgs option
  `services.scx-loader` with `config.default_sched`, not a hand-rolled unit).
  Before wiring a batch
  of new settings, present a placement plan (target file per change) for
  sign-off — the user wants the tree organized and may relocate items.
- **Hand-written systemd units — check for an official NixOS option first**
  (user correction: asked to verify a module option existed before
  re-rolling a hand-written unit; `services.scx-loader` did). Query options
  via skill `mcp-nixos` (`type=options`) or the option manual before writing
  a custom `systemd.services.*` entry.
- **Hand-written systemd units**: unit directives live under `serviceConfig`
  (`ConditionPathExists`, `Restart`, …) — there is no top-level
  `conditionPathExists` option; the eval error just says "Did you mean
  …confinement/conflicts/unitConfig". Kernel-feature services should gate on
  the sysfs path (`ConditionPathExists=/sys/kernel/sched_ext`) so they skip
  cleanly on old generations instead of flapping. **A dry-build cannot catch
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
- **HM user services — enablement lives in `Install.WantedBy`**: home-manager's `systemd.user.services.*` code reads `Install.WantedBy` from the unit attribute set and creates the `default.target.wants` symlink at activation (home-manager `modules/systemd.nix`). Upstream modules that render units often emit **no `[Install]` section**, so a `WantedBy=` override in the unit text's `[Unit]` section is dead code (systemd ignores it there; `systemctl --user enable` fails — no Install section). Wrong wiring shows as `inactive (dead)` + `preset: ignored` after a clean switch (Dec 2026). Set `Install.WantedBy = [ "default.target" ]` in the HM unit attrs.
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
- Shell: **nushell is king's unified shell** — interactive/terminal (foot → zellij → nu; HM config `home-manager/common/configs/nushell/`) and scripting (`rebuild.nu`, repo + one-off scripts are `.nu`; writing them: skill `shell-scripting`). Login shells are `pkgs.bash`. xonsh archived 2026-12-12 (`archive/xonsh/`: HM config, modules incl. prewarmed + engine-autosuggest, scripting skill, `rebuild.xsh`/`plasma-update.xsh`); shed removed 2026-12-12. Don't introduce fish.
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
- The store `sudo` binary is broken (the immutable store can't permit setuid); always use the setuid wrapper `/run/wrappers/bin/sudo`.
- NixOS store hashes are easiest to find by attempting a build and using the hash in the build log.
- **Searching `/nix/store`:** for store paths by name, use **fd** (`fd -H 'pattern' /nix/store`) — sub-second to ~9s wall, always current. For the inverse — which package provides a file path (`nix-locate 'bin/foo'`) — use **nix-locate**: its DB is **prebuilt via the `nix-index-database` flake input** (weekly upstream; NixOS module wired in `hosts/default.nix`, overriding `programs.nix-index.package`), so it works out of the box. Two caveats: (1) the prebuilt DB indexes **nixpkgs packages only** — self-maintained/overlay packages (pi-web, …) have store paths it doesn't know; use `fd` for those. (2) Refresh with `nix flake update nix-index-database` when you want fresher coverage. **Don't** try to build the DB locally with `nix-index` — it's broken on this box (ai-memory page `notes/king-nix-rebuild-quirks` has details). Both tools are *path* searches, not content.

## Validation

Validate config changes before calling them done through nix-agent MCP
(skill `nix-agent`) — quick gate: `eval_config` smoke; full ladder:
`check("lint")` → `check("dry-build")` → `diff()` → `switch()`. Raw shell
(`nix eval`/`nix build`/`nvd diff`) is the human/rootless fallback.
`./rebuild.nu` stays the human entrypoint.

Home-manager pi extensions (`home-manager/king/pi/extensions/*/index.ts`) are
wired as raw store paths — pi type-strips them at session start, so no build
step catches TS syntax errors. Syntax-check an edited extension rootless
before rebuild: copy it to a scratch dir, symlink its npm deps (e.g. `typebox`
from pi-web's `node_modules/`) into the scratch `node_modules/`, and run
`node --no-warnings -e 'await import("./<file>.ts")'` (node 24 strips types
natively) — a clean import means the module parses and its top level runs.

## Large refactors (draft-first)

For repo-wide restructuring (flake inputs, host layout):
1. Write drafts to `~/nix-config/draft/` — originals untouched until the user approves.
2. `git add -N draft/...` then `nix-instantiate --parse <file>` for a syntax check on each draft (untracked files are invisible to flake eval otherwise).
3. Before swapping in, re-check `git status`/`git log`: the user may have committed changes to the originals since you drafted (a stale draft would silently revert them). If the tree moved, regenerate the draft from the new HEAD before `cp`-ing.
4. Swap in (`cp`), refresh `flake.lock` for any input changes, delete `draft/` (`git reset -- draft && rm -rf draft`).
5. Verify rootless with the eval smoke test + `nix build`; report the
   changeset to the user (apply via `./rebuild.nu`).

Same pattern for doc rewrites (e.g. `AGENTS.md`): draft the new version as a separate file (`new_agents.md`, `git add -N`'d), show the user `delta AGENTS.md new_agents.md` hunks, and swap in only after the user picks hunks — the user compares directly and may reject individual changes. **While a draft exists, all further edits to that content go into the draft, not the original** (user correction: an edit meant for the AGENTS consolidation draft landed in AGENTS.md and had to be reverted — the original stays untouched until the user accepts the comparison).
