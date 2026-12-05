---
name: git-signing-hang
description: "Use when git commands hang on king — almost always a signed commit blocked on GPG passphrase with no reachable pinentry. Trigger signals: 'git commands are hanging', 'git commit hangs', 'gpg waiting for passphrase', 'commit stuck', 'no pinentry', 'GPG_TTY', signed commits never complete."
---

# git-signing-hang

King signs every commit by default (`signByDefault = true` +
`signer = gpg2` in `home-manager/king/git/default.nix`). When no pinentry
is reachable, `gpg` blocks forever on the passphrase prompt and the git
command hangs with it — git itself is fine.

## When to Use

- A `git commit` (or any signing git op) sits forever with no output.
- Symptom chain to confirm: hung `git commit` → child
  `gpg --status-fd=2 -bsau <keyid>` → gpg blocked on gpg-agent → agent
  waiting on a pinentry that doesn't exist / can't prompt.

## Diagnosis procedure

1. Rule out repo locks first: `ls .git/index.lock .git/HEAD.lock` and
   `timeout 5 git status` — if those are fine, the hang is in a hook or
   the signing step, not the index.
2. Find the stuck pair: `ps aux | rg "git|gpg|pinentry"` — look for a
   `gpg ... -bsau <keyid>` child of the hung git.
3. Confirm what gpg waits on: `cat /proc/<gpg-pid>/wchan` (e.g.
   `unix_stream_read_generic` = blocked reading gpg-agent's socket) and
   `tr '\0' '\n' < /proc/<gpg-pid>/environ | rg "GPG_TTY|PINENTRY"`.
   Unset `GPG_TTY` means even a curses pinentry couldn't prompt.
4. Check pinentry reachability: `ls /run/current-system/sw/bin/*pinentry*`
   (a store path existing in the closure is NOT enough — it must be in
   `/run/current-system/sw/bin` or on PATH), plus
   `rg -i pinentry ~/.gnupg/gpg-agent.conf` for a `pinentry-program`.
5. Plumbing sanity: `echo test | timeout 10 git hash-object --stdin`
   should succeed — proves git core works and isolates the hang to
   signing.

## Fix

- **Unstick now** (commit not yet created, safe to kill): kill the gpg
  child then the git parent; redo with `git commit --no-gpg-sign` if
  needed.
- **Permanent**: set `programs.gnupg.agent.pinentryPackage` in
  `system/programs/default.nix` (currently `pkgs.pinentry-gnome3` —
  DBus popup, works from any terminal, no GPG_TTY needed). Verify with
  the eval smoke test + `dry-activate` (skills `nix-verify`), human runs
  `./rebuild.sh`.
- After activation, restart the running agent so it picks up the new
  PATH/config: `gpg-connect-agent RESTART /bye`.
- Test: `git commit -m "test"` → passphrase popup → signed commit.

## Pitfalls

- **pinentry-gnome3 prompts via the desktop session's DBus** — commits
  from a plain TTY/ssh session without DBus access still get no prompt.
  If headless signing is needed, add `pinentry-curses` and export
  `GPG_TTY=$(tty)` instead.
- Don't debug git itself (hooks, fsmonitor, index) before checking for a
  `gpg` child process — with `signByDefault = true` the signer is the
  usual suspect.
- `gpg-connect-agent agent-info /bye` may return `ERR ... Unknown IPC
  command` when the agent socket is wedged; that's a symptom, not the
  fix.