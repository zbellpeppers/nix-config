---
name: git-signing-hang
description: "Use when git commands hang on king — signed commits/pushes blocked on GPG: either a passphrase prompt with no reachable pinentry, or a wedged gpg-agent IPC socket, or keyboxd not running. Trigger signals: 'git commands are hanging', 'git commit hangs', 'git push hangs', 'gpg waiting for passphrase', 'commit stuck', 'no pinentry', 'GPG_TTY', 'gpg-agent stuck in deactivating', 'systemctl restart gpg-agent hangs', 'scdaemon', 'keyboxd', 'gpg -K hangs', 'signing probe hangs'."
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
  child then the git parent; report the hang — never retry with
  `--no-gpg-sign`.
- **Permanent**: set `programs.gnupg.agent.pinentryPackage` in
  `hosts/king/programs/default.nix` (currently `pkgs.pinentry-gnome3` —
  DBus popup, works from any terminal, no GPG_TTY needed). Verify with
  the eval smoke test + `dry-activate` (skills `nix-verify`), human runs
  `./rebuild.sh`.
- After activation, restart the running agent so it picks up the new
  PATH/config: `gpg-connect-agent RESTART /bye`.
- Test: `git commit -m "test"` → completes → signed commit.

## Wedged agent IPC (no passphrase involved)

**king's signing key has NO passphrase** (user-confirmed, Dec 2026) — so a
hang on a passphrase-free key is NOT a prompt problem. It's a wedged
gpg-agent IPC socket: every op that touches the agent queues behind it,
including `gpg --bsa` signing, `git push` via the agent's SSH socket
(`SSH_AUTH_SOCK=/run/user/1000/gnupg/S.gpg-agent.ssh`),
`gpg-connect-agent`, and even `systemctl --user restart gpg-agent` itself.

- **Symptom**: `systemctl --user status gpg-agent` shows
  `Active: deactivating (stop-sigterm)` or `(final-sigterm)`; a restart job
  sits pending for minutes. Observed root cause: an orphaned
  `scdaemon --multi-server` (spawned by an earlier SSH-socket session)
  holding the unit's cgroup open — systemd waits for it forever.
- **Recovery**: find the holdout process in the unit's cgroup (the CGroup
  listing in `systemctl --user status gpg-agent`, or
  `ps aux | rg scdaemon`), SIGKILL it — the pending restart job then
  completes and the agent returns to `active (running)`.
- **Probing**: always `timeout` + capture the real exit code —
  `timeout 15 gpg-connect-agent agent-info /bye; echo $?` (124 = wedged).
  Never pipe the probe (`... | head` returns the pipe's exit code — this
  once made a hung probe read as success).
- After recovery, prove signing before retrying git with a
  **stdin** probe (never a file argument — see Pitfalls):
  `echo test | timeout 20 gpg --batch -bsa >/dev/null 2>&1; echo $?`
  must return 0 fast and produce a `BEGIN PGP` block.
- **Pinentry absent from `/run/current-system/sw/bin`** (pre-activation)
  is expected and irrelevant for this no-passphrase key — don't gate
  commits on it; test the actual signing path.

## keyboxd not running (hang with a healthy agent)

king's signing key is a **local keybox key** (rsa4096 in
`~/.gnupg/private-keys-v1.d/*.key`; `gpg -K` lists it under
`[keyboxd]` header). No smartcard — `gpg --card-status` failing with
"No such device" is expected, not the fault.

- **Symptom**: `gpg-connect-agent agent-info` answers instantly (agent
  IPC healthy, so NOT the wedged-socket mode above) but `gpg -K` and
  signing ops hang forever — gpg blocks on keyboxd, which the agent
  spawns **on demand** and can leave unstarted after boot/restart.
- **Diagnose**: `ps aux | rg keyboxd` and
  `ls /run/user/1000/gnupg/S.keyboxd` — absent socket + hung `gpg -K`
  = keyboxd never came up. Once it starts (agent spawns it), `gpg -K`
  and signing work immediately — no restart of anything needed.
- This mode survived a full reboot + fresh agent once, so "reboot fixed
  it" is not diagnostic; compare `agent-info` (fast) vs `gpg -K` (hang)
  to tell it apart from a wedged agent.

## Pitfalls

- **Never probe signing with a file argument**: `gpg --batch -bsa <file>`
  writes `<file>.asc` **next to the input** — as non-root against
  `/etc/hostname` it fails instantly with `can't create … Permission
  denied` and never exercises signing at all (or, once keyboxd was up,
  the failure reads as "signing broken" while it was fine). Correct
  probe: `echo test | timeout 20 gpg --batch -bsa` (stdin → stdout).
  A broken probe cost a long wrong hunt for a pinentry/agent cause.
- After a hung or aborted commit attempt, **reconcile before re-staging**:
  `git log --oneline -3` + `git status --short` — the aborted run may have
  landed the commit or left the index half-staged.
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