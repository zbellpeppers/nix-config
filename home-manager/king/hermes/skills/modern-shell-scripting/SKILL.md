---
name: modern-shell-scripting
description: "Port a shell script to a shell whose idioms you're unsure."
author: "Zachary Bell Peppers"
version: "1"
metadata:
  hermes:
    tags: [shell, scripting, porting]
    related_skills: []
---

# Modern Shell Scripting

Use when writing or porting a shell script to an interpreter whose idioms you are not certain of — elvish, nushell, and similar modern shells. The goal is a faithful, readable port that runs, not a bash translation you guess line by line.

## Workflow

1. Install the interpreter first. On this NixOS box run it rootless with `nix run nixpkgs#<pkg> -- <args>` (no commit, no root). Confirm it boots: `nix run nixpkgs#<pkg> -- --version`. The package name often differs from the CLI name — `nu` is ambiguous, use `nushell`; the elvish package is `elvish`.
2. Treat every construct whose syntax you are unsure of as a hypothesis to test, never something to trust from memory or a half-read doc.
3. Test each uncertain construct in isolation: write a tiny probe to `/tmp`, run it with `nix run nixpkgs#<pkg> -- /tmp/probe.<ext>`, and read the actual compile/runtime output. Iterate the probe until it parses and runs, then apply the known-good form to the real script.
4. Prefer authoritative sources for idioms: context7 (`/websites/elv_sh` for elvish) and the project's raw repo markdown. `web_extract` returns search results only in this environment — fetch page bodies with curl or the browser tool instead.
5. Verify the finished script actually parses and runs before claiming it works. A port that only looks right is not done.

## Decision: which shell

- Elvish stays in the traditional shell text-stream paradigm, so a port reads most like the original bash/shed script and the "differences" are mostly idioms. It has more name-resolution gotchas (`$args` indexing, no `$1` in functions).
- Nushell is object/table-oriented, so its `try { } catch { }` maps cleanly onto a script whose spine is "rebuild, then restore on failure", but command output and paths become structured data rather than text — the port diverges more from bash.
- Xonsh is Python with a subprocess RHS: scripts are plain Python plus `@()`/`$()`/`!()` in command positions. Its default is `set -e`-style raise-on-failing-command, which most bash ports must explicitly turn off — see `references/xonsh-idioms.md`.
- Either way, installing it and iterating by running is what makes it easy; guessing the idioms is what makes it hard.

## Pitfalls

Confirmed elvish gotchas live in `references/elvish-idioms.md` (no `$1`/`$#`, no hyphens in variable names, arg capture with `|@a|`, `read:line`, exit hooks). Read that file before writing elvish.

Confirmed xonsh gotchas live in `references/xonsh-idioms.md` (`-n` is parse-only, raise-on-failure defaults, `$( )` vs `!( )`, `$( )` captures instead of printing, bare subprocess stdout bypasses the buffer, no bare command in `if`, `$ARGS`/`$ARGn`, `@()` splicing, `cp`→`copyfile` mode, sed backreferences, sqlite history DB path). Read that file before writing xonsh.
