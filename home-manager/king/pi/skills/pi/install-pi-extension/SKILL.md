---
name: install-pi-extension
description: "Use when installing, removing, or upgrading a third-party pi extension/package (npm or git). Trigger signals: 'install a pi extension', 'add pi-<something> to pi', 'pi plugin', 'remove a pi extension', extension not loading."
---

# install-pi-extension

Install a third-party pi extension into this nix-managed pi setup.
Complements the `pi-config` skill (the map); this is the procedure.

## Procedure

1. **Verify the package exists** — `npm view <name> name version description`.
   Names are often ambiguous; check for scoped variants
   (`@scope/pi-foo`) and pick the maintained one.
2. **Vet before wiring** — extensions execute code and may rewrite tool
   calls. Read the README (what hooks it uses, is compaction lossy?),
   skim the source, and check community reports (r/PiCodingAgent,
   awesome-pi lists). Say the risk to the user before installing.
3. **Find external binary dependencies** — if the extension shells out to
   a CLI (e.g. `pi-foo` → a `foo` binary), add that binary to
   `home.packages` in `home-manager/common/default.nix`. Both the pi CLI
   and the pi-web unit see the home-manager user profile, so this covers
   both. A missing binary often fails *open* (silent degradation), not loud.
4. **Wire it** in `home-manager/king/pi/default.nix` — BOTH arrays:
   - `packages = [ "npm:<name>" ]` — installs the package
   - `extensions = [ "<ext-name>" ]` — enables it
   (npm-named extensions go in the npm list in `default.nix`; in-repo
   extensions instead live in `pi/extensions/<name>/` and are listed in
   `pi/extensions/default.nix` — skill `pi-config`.)
   Extension name = package name minus any `@scope/` prefix
   (pattern: `npm:@juicesharp/rpiv-todo` → `"rpiv-todo"`).
   For git sources: `packages = [ "git:github.com/<org>/<repo}" ]`.
   Third path — CLI-driven file installs: some CLIs generate a
   self-contained extension file (one ESM `.js`, no pi manifest key).
   Generate it adhoc with the agent dir redirected
   (`PI_CODING_AGENT_DIR=$(mktemp -d) … install pi`), vendor the file
   into `home-manager/king/pi/<name>/`, and wire
   `"${./<name>/<file>.js}"` in `extensions` — declarative, and removal
   is one array entry. Regenerate + diff on version bumps. Avoid the
   vendor's own live-file installer writing straight into
   `~/.pi/agent/extensions/`: that dir is pi-owned and survives
   rebuilds, so it drifts from the repo.
5. **Validate** — eval smoke test (inert).
6. **Activate (human)** — `./rebuild.xsh`, then
   `systemctl --user restart pi-web`. Extensions load at process start;
   a running session needs `/reload` (CLI) or a restart (pi-web).
7. **Verify live** — clean pi startup (extension load failures print
   warnings); run the extension's own status command if it has one
   (e.g. the extension's `/name status` command). To check loading
   without restarting the user's pi-web session: after the nix switch,
   run headless `pi -p '<trivial prompt>' --no-mcp` — it loads the
   configured extensions and exits; load failures print warnings, so
   exit 0 + no warning lines = clean. Costs one model call; ignore any
   ai-memory session-start briefing in the output (noise, not errors).
8. `git add -N` new files; never commit/push (human-only).

## Removal (full procedure)

Removing takes three surfaces, not one:

1. **Repo** — `home-manager/king/pi/default.nix`: drop the `packages`
   entry, the `extensions` entry, and any `config.json` home.file block.
   If the extension depended on an external binary, drop it from
   `home.packages` (`home-manager/common/default.nix`). Watch for
   look-alike options: `security.rtkit.enable` is RealtimeKit, unrelated
   to anything named `rtk*` — check what an option actually controls
   before touching it.
2. **Live, immediate (no rebuild needed)** — `pi uninstall npm:<name>`
   removes the npm module; also `rm -rf ~/.pi/agent/extensions/<name>/`
   if the extension dropped a live directory there. With a nix switch
   done first (settings.json already updated), uninstall won't clobber
   the store symlink — its "No matching package found" line means the
   settings-side found nothing, and the npm module is still removed.
3. **Stale-by-design**: `~/.pi/agent/settings.json` is a store symlink
   and keeps listing the extension until the next `./rebuild.xsh` —
   worst case a load warning in the current/next session. Harmless.

Verify after removal: `command -v <bin>` returns nothing, and run one
command the extension used to intercept and confirm raw output (e.g.
after removing a rewrite extension: the command prints its true, unrewritten
output).

## Pitfalls

- **Extensions with an external backend** (memory stores, LLM/embedding
  APIs): verify the whole chain from inside the current session with a
  standalone script that requires the extension's own npm dependencies from
  `~/.pi/agent/npm/node_modules/` against a throwaway data file, before
  asking the user for a fresh session.
- **packages without extensions** = installed but inert; **extensions
  without packages** = load failure. They come as a pair.
- The extension name is not always the npm name — check the package
  manifest/README when a name doesn't load. Inspect without installing:
  `npm pack <pkg> && tar -xzOf <pkg>-*.tgz package/package.json | jq '.pi'`
  — a `pi.extensions` array confirms pi-compatibility and shows the entry
  file (pi-rtk-optimizer, Dec 2026).
- **Lossy output rewriting** (output-compaction extensions and similar)
  can change what the agent sees and has caused corrupted assumptions in
  the wild — and can silently mangle mission-critical commands. pi-rtk-rewrite
  was removed from king 2026-12 for exactly that reason. When evaluating a
  rewrite extension, start with rewrite notifications on; for audit/debug
  sessions disable lossy stages in its config.
- Extension config files (`~/.pi/agent/extensions/<name>/config.json`) are
  live user data: if the user tunes settings via the extension's UI, nix-managing
  the file means a rebuild clobbers those UI edits. Exception: deliberately
  chosen *defaults* the user wants persistent (e.g. suppressing an
  extension's notification toggle) can be a **partial** config under
  `home.file` — extensions merge partial files over built-in defaults — but
  warn that any UI edits to that file are lost on the next rebuild.
- **Two compaction/rewrite extensions at once** (any rewrite extension
  plus an output compactor) both rewrite/replace bash results — expect
  interference. king runs one (vendored tokenjuice, 2026-12-12) by
  deliberate choice; pi-rtk-rewrite and pi-rtk-optimizer were both removed
  for command-rewriting risk (the optimizer also truncated head-only,
  dropping tail errors). If stacking
  layers is ever intentional, keep one as the default and toggle the other.
- **Compaction extensions come in two shapes.** Flow *replacers*
  (pi-voluntary-compaction, removed 2026-12-13) run beside Pi's compaction:
  disable the built-in in `pi/default.nix` `settings`
  (`compaction = { enabled = false; }`) or the two flows compete — startup
  warning: "replaces built-in auto-compact; disable auto-compact to avoid
  competing compaction flows". Flow *interceptors* (pi-vcc, current) hook
  `session_before_compact` and replace the summarizer: the built-in must
  stay ON — with `enabled = false` the threshold trigger never fires and
  auto-compaction silently dies (only manual `/compact` works).
- Removing an extension: see the Removal section above — repo entries
  alone leave the live npm module and extension dir behind.
