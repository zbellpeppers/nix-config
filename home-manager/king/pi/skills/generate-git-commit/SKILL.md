---
name: generate-git-commit
description: "Use when asked for a git commit message or a one-line summary of current repo changes. Trigger signals: 'commit message', 'write a commit msg', 'summarize the changes', 'what should I commit'."
---

# generate-git-commit

Produce ONE concise, descriptive commit line for the current changes in
`~/nix-config`. This skill only *generates* the message — never commit,
push, or run `./rebuild.xsh` (those are human actions; switch/boot commit
themselves).

## Procedure

1. `git -C ~/nix-config status --short` — the change inventory.
   Intent-to-add files (staged as `A `) are included in `git diff`, so one
   `git -C ~/nix-config diff` covers both modified and new files.
2. Read the diff and find the *dominant intent* — what the change is FOR —
   not a file-by-file enumeration. Group related hunks under that intent.
3. Write one line: imperative mood, descriptive, ≤ ~72 chars, no body,
   no "update files"-style filler. Prefix with a scope when it helps
   (`pi:`, `king:`, `nix-config:`). Multiple distinct intents → say so and
   suggest splitting, then give the best single line.
4. Output only the message. Nothing else is run.

## Pitfalls

- Never list every touched file — the intent is the message.
- Never let secret values (agenix names are fine, values are not) appear
  in the message.
- Don't invent scope the diff doesn't show; when unsure, drop the prefix.
