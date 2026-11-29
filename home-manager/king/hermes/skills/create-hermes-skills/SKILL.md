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

## Two deployment paths

1. **Agent-owned** — `~/.hermes/skills/<name>/SKILL.md`, written via `skill_manage`. For general agent skills that are never repo-managed.
2. **Repo-managed (declarative)** — `home-manager/king/hermes/skills/<name>/SKILL.md` in the nix-config flake. The module symlinks it into `~/.hermes/skills/<name>/` at activation, and the store path becomes the live copy. Edit the repo file only; never the live symlink.

If the target skill is already repo-managed, the live directory is a store symlink — do not edit it. To modify: edit the repo file, `git add`, rebuild. An in-flight session keeps its loaded copy until `/new`.

## Procedure

1. Decide the path (agent-owned vs repo-managed) and read the current skill (skill_view for agent-owned; read_file for repo-managed).
2. Rewrite the body for hermes: tools, commands, workflow the hermes agent actually has — not the goose/other-tool's extension tools. Structure a skill as Procedure → When to Use → content, not as a paste of someone else's SKILL.md.
3. Frontmatter must pass hermes's authoring lint (see references/frontmatter.md): name, description ≤60 chars, author, version, metadata.hermes.tags + related_skills.
4. Body: `## When to Use` right under the title; procedure first; pitfalls attached to the step they affect; no session narratives.
5. If repo-managed: `git add` the skill directory (untracked directories break the whole flake evaluation), rebuild, smoke-test the live link: `readlink -f ~/.hermes/skills/<name>` points at the store and `md5sum` of the live SKILL.md matches the repo.
6. Repo-managed skills are read-only live — the agent cannot self-improve them in place. Its self-improvement writes stay in its own skills dir.

## Pitfalls

- Verify by file contents, not the live symlink — after a repo-managed edit, the live path will still show the old content until rebuild.
- Don't hand-write a nifty `home.file` mapAttrs when the module already supports the shape — check the module first (documents vs hermesHomeFiles vs home.file).
- A goose-style skill (e.g. `web-search` from goose) describes extension tools that do not exist in hermes — re-target the body to the tools in this MLAgent.

## references/

- `references/frontmatter.md` — the exact frontmatter shape and the lint rules (description ≤60 chars, quoting, required sections).
