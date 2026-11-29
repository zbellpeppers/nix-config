# Frontmatter lint rules

## Required

```yaml
---
name: <skill-name>                    # lowercase, hyphens, max 64 chars; must match the directory
description: "Use when <trigger>. <behavior>."   # ≤60 chars, one sentence, trigger first, ends with a period
author: "<full name>"                # the person who owns the skill
version: "1"                         # integer string
metadata:
  hermes:
    tags: [<topic-tag>, ...]          # 3–5 lowercase tags, no skill-count noise
    related_skills: [<skill>, ...]    # must name skills that exist in ~/.hermes/skills/
---
```

## Notes

- Quote the description — it contains a period and often commas; unquoted is a YAML error.
- `description` is the index line: one sentence, trigger first, ends with a period, and never repeat the category name (the index shows it beside the name). Anything longer than 60 chars gets clipped.
- `related_skills` entries must be real skill names — a dead pointer makes the index lie.
- `argument-hint` and `license` are optional, as they are in ponytail (`argument-hint: "[lite|full|ultra|off]"`, `license: MIT`).
- Frontmatter that passes this shape lints clean: `lint warnings` from skill_manage (missing version/author/metadata/section) mean the skill is incomplete.

## Body shape

1. `# <Title>`
2. `## When to Use` — right under the title; explicit trigger conditions.
3. Procedure, then details; pitfalls attached to the step they affect.
4. No session narratives, no changelog, no "this skill was adapted from…".
