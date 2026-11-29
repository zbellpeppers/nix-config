---
name: create-skills
description: Create, vendor, or update goose skills managed in the nix-config repo (home-manager/king/goose/skills/). Use when the user asks to add a new skill, turn a workflow into a skill, override a builtin skill, or troubleshoot skill discovery.
---

# Creating goose skills (nix-managed)

On this machine, goose skills are managed in the nix-config flake and
installed by home-manager. Adding a skill = adding a file + a rebuild.
No nix edits are ever needed — `home-manager/king/goose/default.nix`
auto-discovers every subdirectory of `home-manager/king/goose/skills/`.

## Where skills live

| Scope | Path | Use for |
|---|---|---|
| Global (default choice) | `~/nix-config/home-manager/king/goose/skills/<name>/SKILL.md` → `~/.agents/skills/<name>/` | Anything personal/recurring |
| Per-project | `<repo>/.agents/skills/<name>/SKILL.md` | Workflows scoped to that repo (only seen when the session's cwd is under it) |
| Plugin | `~/.agents/plugins/<plugin>/skills/<name>/` | Bundled/shareable skill sets |

Prefer the nix-managed global path: it is versioned, synced, and survives
rebuilds.

## SKILL.md format

```markdown
---
name: my-skill
description: When to use it and what it does.
---

Body: direct, numbered steps. Verification steps where relevant.
```

Frontmatter rules (enforced by goose):

- `name` — required. Lowercase letters, digits, hyphens only; max 64
  chars; no leading/trailing hyphen; must match the directory name.
- `description` — shown in every session's skill list, so write it
  trigger-oriented: say *when* to use the skill, not just what it is.
- Optional `metadata:` map for extra frontmatter fields.

Supporting files (scripts, templates) go in the same directory; the body
can reference them by relative path. Keep the body tight: the description
is always in context, the body is loaded only when the skill is used.

## Shadowing builtins

Goose ships builtin skills compiled into the binary (served as
`builtin://skills/<name>`). Discovery scans filesystem dirs first
(project `.agents/skills` → `~/.agents/skills` → legacy dirs → plugin
dirs) and only adds a builtin if its name was not already seen. So a
same-named skill in `~/.agents/skills/` fully shadows the builtin — it
disappears from `goose skills list`. To override a builtin (e.g.
`web-search`, `goose-doc-guide`), vendor it under the exact same name.

To get a builtin's original text: `crates/goose/src/skills/builtins/` in
the `aaif-goose/goose` GitHub repo (fetch via raw.githubusercontent.com).
Note: the builtin `goose-doc-guide` contains a `{{GOOSE_DOCS_ROOT}}`
placeholder that is only substituted for the builtin itself — hardcode the
docs root in a vendored copy.

## Workflow

1. Write `~/nix-config/home-manager/king/goose/skills/<name>/SKILL.md`
   (check the name rules above; make sure the name is unique among
   existing skills — duplicates silently shadow each other).
2. Validate: `/run/wrappers/bin/sudo /etc/agent-nix-rebuild dry-build`
3. Activate — ask the user first:
   `/run/wrappers/bin/sudo /etc/agent-nix-rebuild test`
   (or let the user's next `nrs` switch do it).
4. Verify: `goose skills list` shows the skill with a `/nix/store/...`
   location, and a *new* session lists it under `# Skills`.

## Gotchas

- New skill dirs are untracked until committed. The agent rebuild wrapper
  rsyncs the working tree to `/etc/nixos`, so dry-build/test work even
  pre-commit. A bare `nix eval` (Lix-backed on this box) from the repo,
  however, needs the files at least intent-to-add (`git add -N .`) — the
  rebuild script does that for non-test commands automatically.
- `builtins.readDir` only sees *direct* subdirectories of `skills/` — no
  nested skill folders.
- Duplicate names across directories do not error: the first directory in
  discovery precedence wins and later ones are silently ignored.
- Skills take effect in new sessions; the current session keeps the skill
  list it started with.
- If a vendored skill stops working after a goose upgrade, diff against the
  builtin source path above — goose may have changed the builtin the user
  is shadowing.
