---
name: hermes-skills
description: "Use when managing hermes skills: repo skills, external_dirs, write_approval, self-review."
---

# hermes skills (repo-managed)

## When to Use

How hermes skills load and are managed on this box: adding/editing
repo-managed skills, the `skills.external_dirs` mechanism, the
`skills.write_approval` gate, and the self-improvement review's skill rules.
Hermes config (settings/plugins/HERMES_HOME files): skill `hermes-config`.
Repo layout, rebuilds, secrets: skill `nix-config`. Full `skills.*` key
schema: `home-manager/king/hermes/docs/hermes-yaml-reference.yml`.

## Skill sources (tiers)

- **Repo-managed** — `home-manager/king/hermes/skills/` exposed via
  `skills.external_dirs` (a store path, repinned each activation). READ-ONLY
  at runtime; the source of truth for skills we maintain.
- **Profile-local** — `~/.hermes/skills/`. Where `skill_manage` creates new
  skills (gated by `write_approval`). Not for maintained skills.
- **Generated** — `ai-memory-*`, installed by `ai-memory.nix` from the flake
  input at build time. Build artifacts; never hand-edit.
- **Bundled catalog** — `apple/`, `creative/`, … under `~/.hermes/skills/`
  (tracked by `.bundled_manifest`). Hermes-managed; leave alone.
- **Plugin-shipped** — e.g. `advanced-delegation:model-routing`.

A dir containing `SKILL.md` is a skill; a dir without one is a category
(children load as `<category>/<name>`). The repo `skills/` tree is grouped
into categories: `nix/`, `code/`, `home-devices/`, `hermes/`, `docker/`.

## Repo-managed skills workflow

- **Add**: `home-manager/king/hermes/skills/<category>/<name>/SKILL.md` with
  frontmatter `name` + `description` (drop it in the skill's category, or add a
  new category as a plain dir); `git add -N` it (flake eval must see it
  tracked); add an INDEX.md line; eval smoke, then commit. It loads after
  rebuild.
- **Edit**: change the repo SKILL.md, keep INDEX.md current, commit; the user
  rebuilds. Never edit the installed copy — the `external_dirs` store path is
  read-only, and `skill_manage` patches against it fail.
- Commits from a gateway session need gpg on PATH (signing is configured;
  the curated gateway PATH omits it): prefix
  `PATH=/run/current-system/sw/bin:$PATH` on the `git commit`.
- A skill improvement is therefore always a repo change, surfaced for the user
  to commit — not an in-place edit.

## skills.write_approval

`skills.write_approval = true` (declared in `settings.nix`) stages EVERY
`skill_manage` mutation — foreground turns and the background review fork
alike — behind `/skills pending` → `/skills diff <id>` →
`/skills approve|reject <id>`. Nothing applies silently; don't bypass the
gate by hand-writing `~/.hermes/skills/`.

## Don't shadow repo skills

A profile-local copy in `~/.hermes/skills/` that duplicates a repo skill can
mask a repo edit (the stale copy hides the change). Keep one source of truth:
the repo. After a repo skill goes live, delete any duplicate
`~/.hermes/skills/<name>` copy.

## Self-improvement review (inline capture)

The periodic self-review (plugin `self-review` 0.3.0+, skill `hermes-plugin`)
inherits this repo's SOUL.md and may save or update skills. Its rules:
- Load this skill and follow it before touching any skill.
- Repo-managed skills are read-only at runtime — never patch the installed
  copy; an improvement is a repo edit (above). The review runs INLINE in the
  parent session (pi's 2026-12-11 redesign — no fork) and makes those repo
  edits directly; it may commit and push its own limited edits (skill
  patches, INDEX.md fixes) but never rebuilds and never sudoes.
- Anything created via `skill_manage` is approval-gated (`write_approval`)
  — staged for `/skills`, never applied silently. (The review edits the repo
  tree directly and does not use `skill_manage`.)
- Generated `ai-memory-*` skills are build artifacts — don't edit them.