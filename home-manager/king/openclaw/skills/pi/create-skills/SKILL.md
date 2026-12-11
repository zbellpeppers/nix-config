---
name: create-skills
description: "Use when creating a new openclaw skill (the declarative repo bundle), improving an existing SKILL.md, or debugging a skill that doesn't load, route, or collide with another. Trigger signals: 'make a skill', 'new skill', 'skill not loading', 'skill never fires', 'write a SKILL.md', 'skill collision' warning."
---

# create-skills

Authoring skills for this openclaw setup. Skills are instructions the model
loads on demand; the `description` frontmatter is the ONLY field the model
sees until the skill is loaded, so it does all the routing.

## Where skills live

- Declarative bundle (this agent's):
  `~/nix-config/home-manager/king/openclaw/skills/<category>/<name>/SKILL.md`
  (categories: `nix/`, `code/`, `pi/`, `openclaw/`, `home-devices/`;
  `radiance-fleet/` sits flat). The HM module copies the tree into one store
  path (`runCommand cp -r`) and loads it via `skills.load.extraDirs` —
  **no Nix edit needed to add a skill**, just add the directory.
- The bundle is the LOWEST precedence tier. Load order (highest first):
  workspace `skills/` → project `.agents/skills` → `~/.agents/skills` →
  managed `<state-dir>/skills` → workshop → bundled → extraDirs (this
  bundle). A same-named skill anywhere higher **shadows** this bundle.
- Store path is read-only at runtime — never edit there; edit the repo copy.
- The pi tree (`home-manager/king/pi/skills/`) is a sibling catalog copied
  verbatim into this bundle. Facts true for both harnesses (machine paths,
  repo conventions) should be applied to both trees; harness-specific
  mechanics (loading, activation, slash commands) legitimately diverge.

## SKILL.md format

```markdown
---
name: lowercase-hyphen-name
description: "What it does + when to use it + trigger signals a user would
type (error strings, phrases, symptoms)."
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

1. `name` matches the directory name; lowercase, hyphens, ≤64 chars. The
   name (and slash command) comes from the frontmatter, NOT the folder path —
   folder depth is organization only. OpenClaw discovers a skill whenever
   `SKILL.md` appears anywhere under a configured root (≤6 levels deep).
2. **Check the name for collisions first.** Unlike pi (first discovered wins,
   silent skip), OpenClaw resolves collisions by precedence tier — the
   highest source wins and the discovery pass reports a per-root summary
   (workspace/project overriding bundled is a warning). Before naming a new
   skill, check what already owns the name: the session's skill list, then
   `rg -l '^name: <name>'` across the repo trees and the gateway package's
   bundled skills (`lib/node_modules/openclaw/dist` area / docs
   `tools/skills.md`).
3. **Description is the index entry.** If the trigger phrasing isn't in the
   description, the skill will never be loaded. Write it for search: include
   the exact phrases and error strings users type. (Docs suggest one line
   under ~160 chars; the existing bundle runs longer trigger-signal style —
   stay consistent with the bundle, don't pad.)
4. Keep the body lean — it enters context in full when loaded. Push bulky
   reference material to `references/<file>.md` in the skill dir and say
   "read `references/x.md` before …".
5. One skill per procedure. Prefer patching an existing skill over creating
   a near-duplicate; near-duplicates split routing and both lose.
6. Write for this machine: absolute paths, real command names (`nix-agent
   build`, `./rebuild.sh`), not placeholders.
7. **A YAML parse slip drops the skill.** OpenClaw reports and skips invalid
   skill files (valid siblings still load) — check the gateway log/discovery
   summary, then eyeball the frontmatter for unterminated strings first.
   Always close every quoted frontmatter value.

## After creating/editing

1. `git add -N <new files>` in `~/nix-config` (flake eval needs new files
   tracked), then the eval smoke test
   `nix eval --raw .#nixosConfigurations.king.config.system.build.toplevel.drvPath`
   (~10–15 s; catches syntax/import/option errors).
2. Commit/push is authorized through the normal commit flow (skill
   `generate-git-commit`); activation is a separate step: nix-agent
   `dry-activate` to verify, `switch` to apply — confirm first when Zachary
   hasn't asked for the switch. `./rebuild.sh` stays the human entrypoint.
3. Skill changes reach the live agent after activation + gateway restart;
   sessions pick skills up via snapshot refresh. Verify: the skill appears
   in a session's skill list, and its body loads through `skills_read`.

## Related openclaw-native mechanisms (not the declarative bundle)

- **skill_workshop** tool — skills the agent learns on its own (drafts,
  change history, undo). king's config runs `autonomous.mode = "propose"`:
  saves drafts only; review with `/learn drafts` and promote keepers into
  the declarative bundle above.
- **skill_library** tool — authoring in the person's personal library
  (shared-gateway mechanism), outside this repo.
- Bundled skills (shipped with the gateway) are NOT immutable: disable
  individually with `skills.entries.<name>.enabled = false`, or gate the
  whole tier with the bundled allowlist (`skills.entries`/bundled allowlist
  in `docs/tools/skills-config.md` of the installed package).

## Maintenance notes (pruning & moving)

- **Pruning buys routing clarity, not tokens**: only descriptions ride in
  every context; bodies load on demand. Don't delete skills to "save
  context". Delete when a skill references dead infrastructure — verify
  liveness first (grep the repo for services/endpoints, check the unit is
  running) before calling anything dead.
- **Moving a skill directory** (e.g. into a new category): `git mv` keeps
  history as a rename; routing is unaffected because skill names come from
  frontmatter, not paths — only the store location changes after the
  rebuild.
- **Deleting a skill** (user-driven audit): `git rm -rq` the dir, then
  (1) fold any content still worth keeping into a surviving skill and
  **move the deleted skill's trigger phrases into that skill's
  `description`** — routing dies with the skill if the triggers don't move;
  (2) sweep references with `rg -ln '<skill-name>'` across the repo,
  **including other skills' prose** — retired skills are often cited as
  examples and must be repointed. The bundle is a plain `cp -r` at build
  time: deleted dirs vanish from the store path on the next rebuild/switch.
- **Not everything belongs in a skill** — pick the home by how it's found:
  directory-local reference knowledge (registry patterns, per-module
  gotchas) → a `README.md` beside the code; a rare diagnostic procedure
  (one exact failure + fix) → an **unpinned** ai-memory `procedure` page
  carrying the literal error strings as searchable content. Do **not** pin
  the page: pinned pages inject at every session start — the same permanent
  cost as a skill, which defeats moving it out. Repoint any skill/comment
  that cited the old home.
