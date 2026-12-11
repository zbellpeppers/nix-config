---
name: generate-git-commit
description: "Use when asked for a git commit message, when the git-commit nudge fires, or for a one-line summary of current repo changes. Trigger signals: 'commit message', 'write a commit msg', 'summarize the changes', 'what should I commit', 'commit nudge', 'split one file into two commits', 'mixed hunk', 'two intents one file'."
---

# generate-git-commit

Produce ONE concise, descriptive commit line for the current changes in
`~/nix-config`, then stage the relevant files, commit with that message,
and push. Activation (`./rebuild.xsh`) stays human-only — never run it.

## Procedure

1. `git -C ~/nix-config status --short` — the change inventory.
   Intent-to-add files (staged as `A `) are included in `git diff`, so one
   `git -C ~/nix-config diff` covers both modified and new files.
   **Exclude `.pi/tasks/`** — pi-background-tasks runtime job logs
   and metadata, machine-generated when jobs run. If they show up staged
   (`A ` entries), flag it and suggest `git rm --cached .pi/tasks/...`
   rather than committing them.
2. Read the diff and find the *dominant intent* — what the change is FOR —
   not a file-by-file enumeration. Group related hunks under that intent.
3. Write one line: imperative mood, descriptive, ≤ ~72 chars, no body,
   no "update files"-style filler. Prefix with a scope when it helps
   (`pi:`, `king:`, `nix-config:`). Multiple distinct intents → split
   into separate commits and **run them one at a time** (user
   correction, Dec 2026): stage + commit each intent, confirm it
   landed, then the next — never batch a multi-commit queue into one
   run.
4. **Check the staged list before every commit** (`git status --short`):
   leftovers from earlier operations — e.g. a `git rm` deletion staged in a
   previous change — get absorbed silently into whatever commit you make
   next. If a staged entry doesn't belong to this intent, unstage it and
   commit it as its own intent first.
5. Stage only the files belonging to this change (`git add <paths>`;
   machine-generated churn stays out — see Pitfalls). New files must be
   fully added, not just `git add -N`.
6. `git commit -m '<message>'` then `git push`.
7. If commit or push hangs (GPG signing/auth blocked on a passphrase with
   no reachable pinentry — ai-memory page `procedures/git-signing-hang.md`),
   kill the hung
   gpg/git processes, report it, and leave the commit for the user. Never
   retry with `--no-gpg-sign`.

## Pitfalls

- Never list every touched file — the intent is the message.
- Never let secret values (agenix names are fine, values are not) appear
  in the message or in the commit.
- Never stage machine-generated churn: `.pi/`
  (bg-job logs), or lockfile-only noise unrelated to the change.
- Don't invent scope the diff doesn't show; when unsure, drop the prefix.
- When a queue has several commit candidates, guard each step
  (`if ! timeout 60 git commit …; then echo FAIL; exit 1; fi`), probe
  signing first (`echo test | timeout 20 gpg --batch -bsa`, stdin — see
  ai-memory page `procedures/git-signing-hang.md`), and stop the queue on any failure.
- If the only dirty files are machine-generated churn, say the tree has no
  commit-worthy change rather than inventing one.
- **`git add` is all-or-nothing per invocation**: one pathspec that matches
  nothing (e.g. a stray bare `aliases.xsh` when the real file is
  `home-manager/common/configs/xonsh/aliases.xsh`) fails the entire add —
  nothing gets staged — and `2>/dev/null` can hide the fatal error, so the
  commit silently ships only part of the intended change (observed Dec 2026:
  a script-port commit landed without its six reference edits; the nudge
  caught them for a follow-up commit). Never suppress `git add` errors; after
  staging, confirm every intended file shows `M `/`A ` in `git status
  --short` before committing.
- **Concurrent sessions share the working tree**: dirty files may be another
  live session's in-flight work (observed Dec 2026: a radiance.yaml model
  switch mid-edit sat dirty next to an unrelated ai-memory change). Commit
  only this change's files (`git add <paths>`), never revert or stash the
  other session's dirty files, and tell the user what was left uncommitted
  and why.
- **Leftovers from a *finished* earlier session are committable**: when the
  nudge fires on changes you didn't make, verify provenance first
  (`git log`, `git show --stat`, and for a move:
  `diff <(git show HEAD:<old-path>) <new-path>`). A completed file move
  from a prior session (observed Dec 2026: rad_fleet.yaml → docs/) is
  yours to commit as its own intent — sweep stale path references
  (README/INDEX/skills) in the same commit. In-flight work from a *live*
  session is not.
- **When the collision is *inside one file*** (another session's hunks mixed
  with yours in the same file — observed Dec 2026: pi/default.nix carried a
  trailing-space strip + an ai-memory reformat from a live session next to
  this session's contextWindow edit), `git add <file>` would absorb their
  work. Stage only your hunks: `git diff <file> > /tmp/pi-scratch/x.diff`,
  keep the 4-line header + your `@@` ranges (sed/awk by hunk header), then
  `git apply --cached` the patch. Verify with `git status` (file shows `MM`
  = your part staged, theirs still in the worktree) and
  `git diff --cached --stat` before committing; leave their hunks untouched
  and mention them in the report.
- **Two intents sharing ONE file with a MERGED hunk** — when git collapses
  both intents' changes into a single `@@` hunk (other hunks are cleanly
  separable, but this one mixes them, joined only by context lines), the
  patch-surgery above can't split it without recomputing line numbers.
  Verified fallback — **temp-isolation** (Dec 2026: `xonsh-scripting/SKILL.md`
  carried a self-review benchmark patch + three rewire wiring lines in one
  mixed hunk; split into `086cfe88` + `7469eea8`):
  1. Back up the FINAL desired state: `cp <file> <scratch>/final &&
     sha256sum <scratch>/final`.
  2. Temporarily revert the SMALLER intent's edits in place (exact inverse
     edits, restoring those lines to their HEAD state).
  3. Verify `git diff <file>` now shows only the other intent; `git add
     <file>` alone; confirm `git diff --cached --name-only`; commit intent A.
  4. `cp <scratch>/final <file>` back; verify the sha256 matches the backup.
  5. Stage intent B's files (including the restored file), check the staged
     list, commit. Clean the scratch dir after.
