---
name: create-hermes-skills
description: "Use when creating, converting or wiring a hermes skill."
author: "Zachary Bell Peppers"
version: "1"
metadata:
  hermes:
    tags: [hermes, skills, nix]
    related_skills: [nix-config]
---

# create-hermes-skills

## When to Use

Any task of creating, editing, converting or wiring a hermes skill — from scratch, or adapting a tool's own skill (goose, an external repo) to hermes.

## Where a created skill lives — default to the repo

Agent-created skills are **repo-managed**: author them in the nix-config flake at
`home-manager/king/hermes/skills/<category>/<name>/`, track via `git add -N`, and rebuild. That is what *stores and tracks* a skill — it is version-controlled, survives rebuilds, and the home-manager module declaratively wires it into `~/.hermes/skills/<category>/<name>/` (symlinking the store path as the live copy).

- **Always start here for a skill you create.** Do not author new skills directly in `~/.hermes/skills/`.
- `~/.hermes/skills/<category>/<name>/` is the *live symlink target*, not an editing location. For a repo-managed skill it points into `/nix/store` — never edit it in place; edit the repo file.
- **Exception — off-repo, agent-owned:** writing straight into `~/.hermes/skills/<name>/SKILL.md` (via `skill_manage`) is only for a skill that is deliberately *not* repo-managed — one you accept is not git-tracked and will not survive a rebuild. Justify that choice; it should be the rare case, never the default.

## Procedure

1. **Author in the repo** unless the skill is intentionally off-repo (see above). Read the current skill first: `read_file` on the repo copy (`home-manager/king/hermes/skills/<category>/<name>/SKILL.md`); use `skill_view` only for an existing agent-owned skill.
2. Rewrite the body for hermes: tools, commands, workflow the hermes agent actually has — not the goose/other-tool's extension tools. Structure a skill as Procedure → When to Use → content, not a paste of someone else's SKILL.md.
3. Frontmatter must pass hermes's authoring lint (see references/frontmatter.md): name, description ≤60 chars, author, version, metadata.hermes.tags + related_skills.
4. Body: `## When to Use` right under the title; procedure first; pitfalls attached to the step they affect; no session narratives.
5. Wire it in: `git add -N` the skill directory (intent-to-add is enough — the flake import sees it; a plain untracked directory does not), then rebuild (`agent-nix-rebuild build` in-sandbox, `nixos-rebuild test`/`switch` in your shell). Smoke-test the live link: `readlink -f ~/.hermes/skills/<category>/<name>` points at the store and the repo copy's `md5sum` matches the live SKILL.md.
6. Repo-managed skills are read-only live — the agent cannot self-improve them in place. Self-improvement edits go back to the repo file (`git add -N`, rebuild), or, for a genuinely off-repo skill, its own `~/.hermes` dir.

## Pitfalls

- Verify by file contents, not the live symlink — after a repo-managed edit the live path still shows old content until rebuild.
- Don't author in `~/.hermes/skills/` for a persistent skill — it is not git-tracked and is lost on rebuild. That is exactly why created skills live in nix-config.
- Don't hand-write a `home.file` mapAttrs when the module already supports the shape — check the module first (documents vs hermesHomeFiles vs home.file).
- A goose-style skill (e.g. `web-search` from goose) describes extension tools that do not exist in hermes — re-target the body to the tools in this MLAgent.

## references/

- `references/frontmatter.md` — the exact frontmatter shape and the lint rules (description ≤60 chars, quoting, required sections).
