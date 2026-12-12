---
name: create-skills
description: "Use when creating a new pi skill, improving an existing SKILL.md, or debugging a skill that doesn't load, route, or collides with another. Trigger signals: 'make a skill', 'new skill', 'skill not loading', 'skill never fires', 'write a SKILL.md', 'skill collision' warning."
---

# create-skills

Authoring skills for this pi setup. Skills are instructions the model loads
on demand; the `description` frontmatter is the ONLY field the model sees
until the skill is loaded, so it does all the routing.

## Where skills live

- Repo copy (the only writable location):
  `~/nix-config/home-manager/king/pi/skills/<category>/<name>/SKILL.md`
  (categories: `nix/`, `code/`, `pi/`, `home-devices/`; a few
  skills sit flat at `skills/<name>/`). The skills module links both forms —
  pi discovers skill directories recursively.
- Choosing the category: `nix/` for nixpkgs/NixOS/system matters,
  `modules/` for this repo's shared modules, `code/` for coding workflows,
  `pi/` for the pi harness itself, `home-devices/` for homelab hardware
  (OPNsense, homelab SSH, home nginx). Genuinely cross-cutting tools stay
  flat. New categories are auto-discovered — no Nix edit needed.
- `~/.pi/agent/skills/` is READ-ONLY (nix-store symlinks) — never edit there.
- The `pi/skills/` home-manager module auto-discovers every subdirectory
  containing a SKILL.md. No Nix edit needed to add a skill.

## SKILL.md format

```markdown
---
name: lowercase-hyphen-name
description: "What it does + when to use it + trigger signals a user would
type (error strings, phrases, symptoms). Max 1024 chars."
---

# Title

## When to Use
Boundaries: what this skill covers and what it does not.

## Procedure
Numbered concrete steps with real paths/commands for this machine.

## Pitfalls
Failure modes discovered the hard way.

## Verification
Checks that prove the work is done.
```

Rules:

1. `name` matches the directory name; lowercase, hyphens, ≤64 chars.
   **Vendoring third-party skills: check the frontmatter `name` against the
   directory name** — upstream dirs can arrive mislabeled (real case,
   Dec 2026: `nix-agent-lint/` carried a skill with `name: nix-agent-init`;
   the loader registers by frontmatter, so the directory's name was a
   phantom — rename the dir to match the frontmatter). Mismatches don't
   break loading (routing keys on frontmatter, not paths); they confuse the
   catalog, collision checks, and INDEX.
   **Check the name for collisions first**: `ls ~/.pi/agent/npm/node_modules/*/skills/` —
   npm extensions ship their own skills, and on a name collision pi keeps the
   first discovered one and *silently skips* the other (startup warning only).
   If a bundled skill owns a generic name, rename the local one to a
   machine-specific name (e.g. `install-pi-extension` when an npm
   extension ships one) and cross-reference the
   upstream skill instead of competing with it.
2. **Description is the index entry.** If the trigger phrasing isn't in the
   description, the skill will never be loaded. Write it for search:
   include the exact phrases and error strings users type.
3. Keep the body lean — it enters context in full when loaded. Push bulky
   reference material to `references/<file>.md` in the skill dir and say
   "read `references/x.md` before …".
4. One skill per procedure. Prefer patching an existing skill over creating
   a near-duplicate; near-duplicates split routing and both lose.
5. Write for this machine: absolute paths, real command names
   (`nix build`, `./rebuild.xsh`, `pi -e …`), not placeholders.
6. **A YAML parse slip silently deletes the skill.** Real case
   (oss-health, Dec 2026): the frontmatter `description` was missing its
   closing `"` — the string never closes, the loader skips the skill, and
   nothing loud surfaces (no journal warning; description was well under
   the 1024-char limit, so length isn't the tell). Second real case
   (nix-agent, Dec 2026): the description was left entirely UNQUOTED and
   contained `Trigger signals: '...'` — a `: ` inside a plain YAML scalar
   reads as a nested mapping ("Nested mappings are not allowed in compact
   mappings"), the same silent skip. If a skill is linked into
   `~/.pi/agent/skills/` but absent from the live skill list: don't trust
   hand-rolled frontmatter regexes — run the REAL discovery loader
   (`loadSkillsFromDir` in the installed pi-coding-agent's
   `dist/core/skills.js`; locate the store path with
   `fd -H 'pi-coding-agent' /nix/store`) against the skills dir and read
   its diagnostics. Always close (or fully quote) every frontmatter
   description containing `: `.

## After creating/editing

1. `git add -N <new files>` in `~/nix-config` (never commit).
2. Inert validation: the eval smoke test
   `nix eval --raw .#nixosConfigurations.king.config.system.build.toplevel.drvPath`.
3. Human runs `./rebuild.xsh` to activate; then `/reload` in an active pi
   session (skill changes only reach the live dir after the rebuild).
4. Verify: skill appears in the startup skill list; force-load with
   `/skill:<name>` to test the body.

## Maintenance notes (pruning & moving)

- **Pruning buys routing clarity, not tokens**: only descriptions ride in
  every context (~26 skills ≈ 1.5–2k tokens); bodies load on demand. Don't
  delete skills to "save context". Delete when a skill references dead
  infrastructure — verify liveness first (grep the repo for
  services/endpoints, check the unit is running) before calling anything
  dead.
- **Bundled skills can't be pruned individually**: skills shipped inside an
  npm extension only go away with the whole package.
- **Moving a skill directory** (e.g. into a new category): `git mv` keeps
  history as a rename; routing is unaffected because skill names come from
  frontmatter, not paths — only the `<location>` changes after the rebuild.
- **Deleting a skill** (user-driven audit, Dec 2026): `git rm -rq` the dir,
  then (1) fold any content still worth keeping into a surviving skill and
  **move the deleted skill's trigger phrases into that skill's
  `description`** — routing dies with the skill if the triggers don't move
  (e.g. `pi-agent-roster`'s pitfalls → `pi-config`
  `description`); (2) sweep references with `rg -ln '<skill-name>'` across
  the repo, **including other skills' prose** — retired skills are often
  cited as examples (create-skills once cited `pi-agent-roster` as its
  rename-eval name) and must be repointed. Skills are store symlinks
  `readDir`'d at eval time: after the next activation the `hm_*` links
  vanish from `~/.pi/agent/skills/<category>/` on their own — verify with
  `ls`, never hand-fix the live dir.
- **Not everything belongs in a skill** — pick the home by how it's found
  (Dec 2026 conversions): directory-local reference knowledge (registry
  patterns, per-module gotchas) → a `README.md` beside the code, since
  anyone editing that dir opens it anyway and it needs no trigger routing
  (`modules-registry` → `modules/README.md`). A rare diagnostic procedure
  (one exact failure + fix) → an **unpinned** ai-memory `procedure` page
  carrying the literal error strings as searchable content (`git-signing-hang`
  → `procedures/git-signing-hang.md`). Do **not** pin the page: pinned pages
  inject at every session start — the same permanent cost as a skill, which
  defeats moving it out. Repoint any skill/comment that cited the old home.
