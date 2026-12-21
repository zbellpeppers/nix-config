---
name: shell-scripting
description: "Write, review, port, or debug nushell (.nu) scripts on king — nushell is king's unified shell for interactive use AND scripting. Use when authoring a nu script, porting bash/POSIX scripts to nu, or hitting nu parse/runtime errors. Trigger signals: 'nu script', 'nushell script', '.nu file', 'port to nushell', 'write a nu script', 'nu raises', 'external command failed', 'unknown_flag', 'unrecognized escape sequence', 'not_a_constant', 'missing_positional', 'nu script cannot find my alias', string interpolation parens, '-- separator nu', 'why did my nu script fail'."
---

# shell-scripting — nushell scripts on king

## When to Use

- Writing, reviewing, porting, or debugging `.nu` scripts: repo tooling
  (`rebuild.nu`-style), one-off automation, bash ports.
- "How do I do X in nushell" questions in a script context.
- NOT covered: interactive config
  (`home-manager/common/configs/nushell/config.nu` — ai-memory
  `procedures/nushell-home-manager-wiring.md`), NixOS/HM operations
  (skills `nix-agent`, `nix-config`).

## Script basics

- Any `*.nu` file; run `nu script.nu [args]`. Shebang `#!/usr/bin/env nu` +
  `chmod +x` for direct execution (`rebuild.nu` does both — check the exec
  bit before assuming `./script.nu` works).
- **Scripts are standalone: `nu script.nu` does NOT load config.nu**
  (verified 0.117.0: `history.max_size` stays default 100000, config-defined
  commands absent). Interactive aliases (`nrs`, `lt`, …) and `$env.config`
  tweaks do not exist inside scripts — define what you use.
- Args: `def main [cmd: string = "switch", ...flags: string]` —
  positionals with defaults + variadic rest.
- **nu parses its own `--flags`**: flags meant for an external command the
  script invokes must come after `--` (`nu script.nu boot -- --fast`), else
  `unknown_flag` / `missing_positional` (rebuild.nu's header documents this).
- Testing: `nu --no-config-file script.nu ...` is deterministic; `nu -c`
  skips config.nu too.

## Core patterns (verified 0.117.0)

Failure semantics — the mental shift from bash:

- A non-zero external exit **raises and aborts** the script (rc propagates).
  `;`-sequenced statements give `&&` stop-on-failure semantics — no `&&`
  plumbing needed.
- `try { ... } catch { |e| ... }` — `$e.msg`, `$e.exit_code`; execution
  continues after the catch. `exit 1` inside the catch exits the script.
  **No `finally`** — duplicate cleanup into both branches.
- `do -i { ... }` swallows failures.
- `cmd | complete` → `{exit_code, stdout, stderr}` without raising — use
  where you'd check rc by hand.

Strings:

- `"..."` — escapes (`\n`) but no interpolation; `$"..."` — both.
- **Literal `(parens)` text inside `$"..."` is parsed as a
  subexpression/command**: `$"failed (system already rebuilt): ($e.msg)"` →
  `Command 'system' not found`, and the resulting error can flip an
  otherwise-tolerated failure fatal (rc 0→1 observed in the rebuild.nu
  port). Keep prose parens out of interpolated strings (em-dash them) or
  use plain `"..."`.
- Regex needs raw single quotes: `split row --regex '\s+'`; `"\s"` is a
  hard error (`unrecognized escape sequence`).

Externals and env:

- `^cmd` forces the external binary (bypasses builtins/aliases):
  `^ss -tuln`.
- Env: `$env.PATH` / `$env.HOME`; assign with `$env.X = ...`.
- List splat into externals: `^cmd a ...$flags b`.
- `~` expansion is positional: works in `cd` and alias arguments, NOT in
  alias command position — absolute paths there.

Data wrangling:

- Tables/records: `where`, `get`, `select`, `reject`, `each`, `transpose`,
  `sort`, `first`/`last`, `to nuon`/`to json` for serialization.
- `%ls` bypasses king's `ls`→eza alias when you need record-shaped output.
- `open` returns a byte stream for files whose extension nu doesn't
  recognize (e.g. `flake.lock`) — parse JSON with
  `open --raw <file> | from json`, not bare `open`.
- History idiom: `history | last 1000 | get command | reverse | where {|c|
  $c starts-with $line} | first`.
- Token split: `($line | split row --regex '\s+' | last)` — trailing space
  yields a trailing `""` element.
- The `input` builtin fails on piped stdin; for a prompt that works under
  pipe AND tty: `^head -n1 | str trim`.

## Pitfalls

Full probe logs: ai-memory `gotchas/nushell-scripting-traps.md` +
`gotchas/nushell-config-loading-and-use-module-names.md`.

1. Prose parens in `$"..."` — the trap that bit the rebuild.nu port.
2. Flags eaten by main's parser — the `--` separator.
3. `$env.config` is strictly validated — assigning an unknown key is a hard
   error (`nu::shell::unknown_config_option`); check `$env.config | to nuon`
   first.
4. `completions.case_sensitive` defaults false — do case-sensitive matching
   yourself.
5. Missing vs POSIX: no `finally`, no set type (`["a" "b"] | any {|x| $x ==
   $cmd}` instead), no `stdin` builtin.
6. `use <path>` module name = the file's basename minus `.nu` — a raw store
   copy inherits the /nix/store hash prefix (config-loading gotcha page).
7. `nu -c` / `nu script.nu` don't load config.nu — add
   `--config ~/.config/nushell/config.nu` when testing config-dependent
   behavior.
8. Reedline/pty testing: nu sends a DSR (`\x1b[6n`) at startup and stalls
   until answered — the harness must auto-reply (recipe on the traps page).

## Things to avoid

- bash-isms: `&&` chains (nu: `;` + raise), `$VAR`/`${VAR}` (nu: `$env.VAR`),
  `[ -f x ]` tests, subshells, `local`.
- Assuming interactive aliases or config exist inside a script.
- Assuming stdin is a TTY (the `input` trap).
- fish-isms — AGENTS.md: don't introduce fish.
- Trusting version-specific behavior without re-probing: everything here
  was verified on **0.117.0** (king's HM nushell, 2026-12-12).

## Testing & debugging

- `nu --no-config-file script.nu <args>` — deterministic happy path AND a
  forced failure path (assert rc, messages, restored state).
- Silent closure failures: `nu --log-level error --log-target file
  --log-file /tmp/agents/x.log ...`.
- Scratch only under `/tmp/agents/` (repo rule; systemd-tmpfiles sweeps
  after 1d).
- Worked example on this machine: `~/nix-config/rebuild.nu` — main with
  positionals + `--`, `complete` for readlink, backup/restore-on-failure,
  commit flow.

## Verification

- `nu --no-config-file script.nu` runs clean on the happy path and on a
  forced failure path (correct rc + messages).
- `nu -c 'version | get version'` confirms the interpreter version the
  script targets.
- Direct-exec scripts: shebang on line 1 + exec bit (`ls -l`).
