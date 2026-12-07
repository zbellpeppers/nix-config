---
name: rtk-rewrite
description: "Use when debugging, tuning, or working around the rtk-rewrite pi extension / rtk command rewrites on king — token-efficient bash output, hidden/elided ls entries, rtk recall, unexpected command rewrites, RTK_DISABLE_REWRITE opt-out, rewrite coverage questions. Trigger signals: 'rtk', 'rtk recall', 'rtk rewrite', '+N hidden', 'why did my bash command change', 'compact output', 'rtk gain', 'rewrite broke', 'RTK_DISABLE_REWRITE'."
---

# rtk-rewrite

`pi-rtk-rewrite` (npm, v0.3.0) + `rtk` 1.3.0 (self-maintained, `modules/rtk/`
— nixpkgs lags at 1.2.1) on king.
Wired in `home-manager/king/pi/default.nix` (`packages` + `extensions`).
Upgrading rtk: bump `version` + refresh `src`/`cargoHash` in
`modules/rtk/default.nix` (see the comment there); the extension itself
needs no change — it only shells out to `rtk` on PATH.

## What it does

Intercepts every `bash` tool call, runs `rtk rewrite "<cmd>"`, and swaps in
the rewritten command when rtk has a rule. Rewritten commands are rtk
proxies that emit token-compact output (`git status` → `rtk git status`).
Fails open: rtk missing, rewrite error, or 5 s timeout → original command
runs unchanged. Extension skips commands already starting with `rtk `
(no recursion).

`rtk rewrite` exit codes: `0` = rewrite, `1` = no rule (run as-is),
`2` = deny rule (run as-is), `3` = "ask" rule + rewritten output.
**On this machine every rule fires as exit 3, and the extension applies
exit-3 rewrites silently** — rtk's "ask" intent never reaches you.

## Opt out

- Per command: prefix `RTK_DISABLE_REWRITE=1 <cmd>` (extension-level skip).
- `RTK_DISABLED=true <cmd>` also disables (rtk-native layer).
- Use for audit sessions, or when a rewrite hides what you need to see.

## Rewrite coverage (tested 2026-12-05, ~90 commands)

Rewritten: `git status/log/diff/show/branch/stash/worktree`, `ls`, `tree`,
`find`, `rg`, `grep`, `cat`/`head`/`tail` → `rtk read [--head-lines N
--tail-lines N]`, `wc`, `ps`, `df`, `systemctl status`, `docker ps`,
`curl --version`, `jq`.

NOT rewritten (run raw): `fd`, `free`, `uptime`, `uname`, `env`, `ip`,
`lsblk`, `journalctl`, `systemctl --version`, all `--version` probes,
`git remote/tag/ls-files/shortlog`, `sort`/`uniq`/`cut`, `printf`, `seq`,
`echo`, and ALL shell constructs: `&&` chains, `;`, `cd … && …`, `VAR=x`,
`sh -c`, quotes, pipes ending in `wc -l` or `head`.

## Pitfalls (found in testing)

1. **Large listings are elided.** `rtk ls`/`ls -la` cap output and print
   `[+N hidden: rtk recall <id>]`. Recover the elided part with
   `rtk recall <id>` (`--full`, `--grep <re>`, `--lines N`, `--list`).
   Never conclude "the directory has N entries" from a bare `rtk ls`.
   Large search result sets are elided the same way (`rg`/`grep` reports
   e.g. "80 matches in 1 file" and hides the rest): recover with
   `rtk recall <id>`, or redirect the search into a file
   (`rg … > /tmp/pi-scratch/x.txt`) and read the file — more reliable
   than recall when you need the full list.
2. **Pipeline rewriting is inconsistent.** rtk rewrites one segment of a
   pipeline, sometimes not the one you'd expect: `ps aux | head` → rewrites
   `ps`; `git log | grep pi` → rewrites `grep` only; `ls | grep f1` →
   `grep` only; `cat big | wc -l` and `cat big | head -3` → no rewrite.
   Don't reason about what ran from the pipeline shape; add
   `RTK_DISABLE_REWRITE=1` when a pipeline must behave exactly as typed.
3. **Error messages get compacted, exit codes don't.** `git status` in a
   non-repo: 138 B → 20 B, but exit 128 preserved. `cat /nonexistent` →
   exit 1 preserved, message reworded. Trust exit codes; expect terse
   error text. `rtk rg`/`rtk grep` no-match: exit 1, empty output (same
   as native).
4. **`docker ps -a` is summarized** as `[docker] N running:` lines —
   stopped/failed containers may not be listed. Use
   `RTK_DISABLE_REWRITE=1 docker ps -a` when container state matters.
5. **`wc -l` drops the filename** for a single file (prints just the
   count); multi-file keeps `name count` lines plus a `Σ total`.
   `grep -c` and `rg -c` counts pass through unchanged.
6. **Missing binaries fail differently.** A rewrite rule exists for
   `tree`, but `tree` isn't installed: native gives exit 127
   "command not found", rtk gives its own exit-1 error. Failures still
   fail — just don't match native wording.
7. **`cat`/`head`/`tail` → `rtk read` verified lossless** on 200 KB text,
   500-char lines, unicode, and binary fixtures (tested on rtk 1.2.1).
   Still, for exact-byte reads (hashing, diffs) prefer the `read` tool or
   the opt-out.
8. **rtk replaced tokenjuice** (removed 2026-12-05): rtk now owns output
   compaction end-to-end. Old `tj_*` tokenjuice artifacts are dead weight;
   `rtk recall <id>` is the recovery path for rtk-elided output.
9. **"rtk mangled my grep" is usually `rg -rn`, not rtk.** When search output
   shows identifiers rewritten (e.g. `/run/agenix` → `n/`,
   `home-manager` → `n`), check the command first: `rg -rn 'pat'` parses as
   `--replace n` and rewrites every match to `n` (skill `pi-config`, Tool
   quirks). rtk rewrites `rg` to `rtk rg` but doesn't touch matched text.
   Diagnose before blaming rtk — and don't disable rtk over it (user
   decision, Dec 2026: token savings clearly outweigh rare mangling). Note
   for audit greps: phrases quoted in-session (user quote + thinking + the
   grep command itself + echoed output) self-inflate any match count — count
   genuine events, not raw occurrences.

## Verify

- `rtk --version` → 1.3.0; `rtk rewrite "ls -la"` → exit 3 + `rtk ls -la`.
- Live check: run `ls -la` in a big dir; rtk format = permission-code +
  name columns (`644  file.txt  0B`), not `drwxr-xr-x`.
- `rtk gain` shows token-savings history.
- Extension load: clean pi startup, no rtk-rewrite warning.