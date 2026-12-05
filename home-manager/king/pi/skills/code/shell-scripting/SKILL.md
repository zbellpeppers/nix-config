---
name: shell-scripting
description: "Use when writing shed shell scripts — king's POSIX shell for all repo scripting (xonsh migration complete). Trigger signals: '.sh' script, 'shed', 'try/catch', 'defer', '>@var' capture, porting xonsh/.xsh to shed, 'shed help', SQR quoted streams, 'quote'/'unquote'/'read -q', 'thru', 'SHED_REMATCH'."
---

# shed Shell Scripting

## When to Use

- Writing a shell script on king. **shed is king's script shell** — the xonsh migration is complete; xonsh remains only as the `queen` user's login shell and an emergency fallback.
- Porting a bash/POSIX/xonsh script to shed, or debugging one that misbehaves under shed.
- Reaching for shed's beyond-POSIX features: `try`/`catch`, `defer`, variable redirection (`>@var`), allocated file descriptors (`{fd}`), command literals (`^(...)`), quoted streams (`quote`/`read -q`), builtins like `thru`/`raise`/`flog`.

Verified against **shed 0.49.1** on king (live runs + the help pages shipped in the package). shed is written in Rust; it aims to run POSIX `sh` and most bash idioms unchanged, and adds features neither provides. Syntax extensions make a script shed-specific — keep them where they earn their keep.

## Environment

- Binary: `shed` (home-manager profile + system). Shebang: `#!/usr/bin/env shed` — repo scripts are `*.sh` (canonical examples: `agent-nix-rebuild.sh`, `rebuild.sh`, `modules/*/update-hashes.sh`).
- Invocation: `shed script args...`, `shed -c 'code'`, `shed -s` (stdin), `--no-rc`, `--rc-path PATH`.
- rc files: shed sources **both** `/etc/shed/shedrc` (NixOS module) and `~/.config/shed/shedrc` (home-manager, managed at `home-manager/common/configs/shed/default.nix`). It does **not** source `/etc/profile` — `/run/wrappers/bin` (setuid sudo wrappers) is prepended by hand in the HM rc. Scripts must not depend on rc state.
- `shed help <topic>` needs an interactive TTY — it fails non-interactively (`Failed to open 'help'`). Offline/scripted reading: the same pages ship as text at `<pkg>/share/shed/help/*.txt` — resolve with `readlink -f "$(command -v shed)"` → `../share/shed/help` (store path rots on rebuild; re-resolve). Topics: `scripting`, `builtin`, `commands`, `redirect`, `param`, `arith`, `variables`, `glob`, `compat` (extensions + deviations catalog), `tips`, `functions`, `jobs`, `ex`, `prompt`, `keybinds`, `autocmd`, `socket`.
- No syntax-check/lint mode was found (no `-n` behavior). Parse errors surface at run time — smoke-test every script (`shed --no-rc script.sh ...` equivalent: run it and check the exit status).

## Anatomy of a script

```sh
#!/usr/bin/env shed
# POSIX-compatible; commands one per line or separated by ;

set -u                      # off by default here — opt in for strictness
trap 'rm -rf "$tmpdir"' EXIT

tmpdir=$(mktemp -d)
try
  curl -fsSL "$url" -o "$tmpdir/artifact"
catch "fetch failed: $url"

count=$(thru "$tmpdir/artifact" | wc -l)   # thru = fork-free cat
echo "lines: $count"
```

- `$?`, `&&`/`||`, `[[ ]]`, `case`, functions, `local`, `getopts`/`OPTIND`, `"$@"`, process substitution `<(...)` all work as in bash/POSIX.
- `set -e` (errexit) is **off by default** (shedrc `set.errexit=false`): a failing command prints nothing and the script continues. `try` blocks force errexit + pipefail on inside the body regardless of outer settings.
- `set -u` errors on unset variables (styled diagnostic, script aborts).
- `local` outside a function is an error.

## Error handling beyond POSIX

### try / catch (shed extension)

```sh
try
  mount "$device" "$target"
catch "could not mount $device"; do
  umount -f "$target" 2>/dev/null
done
```

- Body runs with `set -e` + `pipefail` forced on; first failure jumps to `catch`.
- Four catch shapes: bare `catch` (silent swallow), `catch "msg"` (styled report, then continue), `catch; do ... done` (body only, no report), `catch "msg"; do ... done` (report + recovery post-hook).
- After a caught block `$?` is 0 — the failure never re-triggers outer errexit.
- The catch message is expanded like normal; multiple args are space-joined. `return`/`break`/`continue`/`exit` inside the body propagate normally.
- `raise "msg" "$arg"` aborts with a user-facing styled error (supports `%(1)`-style format slots and `-k`/`-n` keyword/note flags); pair with `try ... catch` for library-style validation.

### defer (shed extension)

```sh
foo() {
  local saved_pwd=$PWD
  defer cd "$saved_pwd"        # fires on function return, LIFO
  cd /some/other/path
}
```

- Fires when the **current scope** exits: function body, brace group, compound-command body, or shell top level. LIFO order.
- **shed 0.49.1 bug — never combine `defer` with piped command substitutions**: a later `$(a | b)` after a `defer` either panics the subshell (`ast.rs:138, "Id does not match Ast"`) or runs the deferred body *inside* the substitution, capturing its output into your variable. A direct `a | b` pipe before a top-level defer can also panic at scope exit. `trap ... EXIT` is unaffected — use it for cleanup in any script that pipes (see `modules/*/update-hashes.sh`).
- **Expansion is eager** — the body captures values at registration time. For lazy (trigger-time) capture wrap in eval: `defer eval 'echo "$x"'`.
- Inside a loop body, a defer fires **each iteration**, not at loop end.
- A failing deferred command does not abort the scope; for fatal cleanup: `defer { cleanup || exit 1; }`.
- `exit` inside a deferred command is a hard stop: remaining defers are skipped, EXIT trap still runs.
- `shopt` output is source-able, so the save/restore idiom is `defer eval "$(shopt core.nullglob)"` before changing it.

## Byte-exact data: variable redirection & fds

### `>@var` / `<@var` capture (shed extension)

```sh
ls -d / >@root                  # stdout into $root, trailing newlines kept
command >@out 2>@err            # both streams captured separately
cat image.png >@blob            # NUL bytes survive — arbitrary bytes round-trip
printf a >@arr[$i]              # capture into an array element
```

- Unlike `$(...)` (strips trailing newlines), captures are byte-exact. Measure with `len -b` (`${#var}` counts characters).
- No read-write form (`<>@name` is a syntax error).
- **Fork caveat**: a capture made inside a forked body (`( ... )`, or a body containing an external command) is lost — capture at the stage itself (`printf x | cat >@b | cat`, not `| { cat >@b; } |`).
- `<@name` builds a fresh reader each evaluation — in a loop it re-reads from the start forever. Hold a descriptor instead: `exec 5<@rec` ... `while ... <&5` ... `exec 5<&-`.
- With `exec`, the capture commits when the descriptor closes; assignments to the variable while the fd is open are discarded at commit.

### Allocated file descriptors (shed extension)

```sh
exec {lock}> /var/lock/mine     # shell picks the fd (lowest free ≥ 10)
flock -n $lock || exit 1
exec {lock}>&-
```

- `{name}` in place of a number on any open operator; the picked fd lands in `$name`. Range 10+ can't collide with hand-written fds 3–9.
- Lifetime follows the redirection (on `exec`: rest of shell; on a command: that command only). The variable is **not** unset when the fd closes — reading it then fails with `Bad file descriptor`.
- Differs from bash, which leaves the fd open after the command.

### Command literals `^(...)` (shed extension)

```sh
eval ^(if x; then y; done)      # shell code, validated at parse time
x=^(echo "$HOME")               # behaves like single quotes at runtime
```

- Body is parsed (syntax-checked before anything runs) but nothing inside expands. Useful with `eval`, and for storing anonymous shell functions: `call "$func" foo` (the `call` builtin executes them).

## Structured data: quoted streams (SQR)

- `quote a b "two words"` → shell-quoted record `a b 'two words'`; `unquote` decodes one layer into fields; `read -q -a fields <<< "$rec"` decodes a record into an array (`read -q field` without `-a` puts the whole record in a scalar).
- Records are newline-separated, fields whitespace-separated, contents quote-encoded — byte-compatible with `sort`/`head`/`uniq`/`wc`, so quoted streams pipe through the standard toolchain.
- Bundled autoloaded functions operate on them: `qmap`, `qwhere`, `qselect`, `qpad`, `qcount`, `qpipe`, `qtable`, `qtrim`, `qname` (header records + `-n` name-based field access). `str split -q -d , "a b,c d"` produces them (quote each part so `unquote` recovers it exactly); `-a name` assigns parts to an array without serializing.
- Read real implementations for idioms: `declare -f qtable` (also `declare -F` lists all function names).
- `declare -A m` for associative arrays; `declare -i x=5+3` for auto-evaluating integers; `declare -p PATH` re-emits as a declare statement.

## Builtins worth knowing in scripts

- `thru` — fork-free `cat`/`tee`: `thru file`, `thru -t dest` (tee), `-S/-T` byte slices, `-F/-U` delimiter slices, `-c` byte count. Delimiters must be a **single byte**; NUL works via `$'\0'` (pitfall 12).
- `len` — byte (`-b`), character (`-c`), or display width (`-w`) of text; wide/combining aware.
- `flog` — formatted log to stderr: `flog warn "message"` (level is **positional**, not `-l`); levels error/warn/info/debug/trace — **only `error` shows by default**: set `FLOG_LEVEL` (e.g. `debug`) to see lower levels; `-p '%L %S:%l'` prefix with file/line/timestamp codes.
- `printf` extensions: `%3r` repeats the argument (count in the **width slot**, not after it), `%h` human-readable IEC byte count, `%q` shell-quoted output, `%(fmt)T` strftime date.
- `[[`/`[` extensions: unary `[ -i "$x" ]` (decimal integer) and `[ -F "$x" ]` (finite float) — **operator before operand**, unlike the bash-ism guess `[ 5 -i ]`.
- `(( expr ))` arithmetic as a command: `(( port > 1024 ))`.
- Mutation operators: `n+=3`, `n-=`, `n*=`, `n/=` (integer); `str+=" more"` appends as string.
- Arithmetic extras: radix literals `2#101`, `16#ff`, `36#z` (base 2–64); transitive variable refs (`y=x; $((y+1))` resolves through x); `-2**2` is 4 (unary minus binds looser than `**`).
- Magic variables recomputed on access: `$SECONDS`, `$RANDOM`, `$EPOCHREALTIME`, `$EPOCHSECONDS`, `$LINES`, `$COLUMNS`, `$-`.
- Arrays are deques/ring buffers: `push`/`pop` (back), `fpush`/`fpop` (front), `rotate`; pop variants print the popped element (`foo=$(pop arr)` — builtin command subs don't fork, so the mutation persists).
- `arrops` for scripted array ops; `seek` for fd cursor movement; `poll`/`lock`/`stat`/`fs`/`pack`/`unpack`/`readint`/`writeint` for binary work; `scry` for fuzzy-picking a line; `chrono` for timers.
- `shopt GROUP.NAME[=true|false]` — printing a shopt emits source-able shell; `set -o pipefail` works as in bash.
- `core.lastpipe=true` is the **default** (bash defaults false): the final pipeline stage runs in the current shell when it's a builtin/function, so `printf '%s\n' a b | while read x; do n=$((n+1)); done; echo $n` prints 2 without a temp file.

## Regex and `[[ =~ ]]` — read carefully

- **Unquoted** RHS: real regex, compiled at parse time (invalid regex = parse error before execution). But an unquoted `(` is minefield territory — it collides with the `^(` command-literal syntax: a mid-pattern or second `(` (`[a-f](def)`, `^([0-9]+)-([a-z]+)$`) is a parse error, while `^([a-z]+)$` parses but **silently no-matches** (rc=1, no diagnostic). Only a literal group like `^(abc)$` reliably matches.
- **Quoted** RHS (`=~ "..."`): treated as a **literal**, not a regex (deviation from bash).
- Workaround for groups: put the pattern in a variable and expand it unquoted:

```sh
re="^([0-9]+)-([a-z]+)$"
[[ 12-abc =~ $re ]] && echo "${SHED_REMATCH[1]} ${SHED_REMATCH[2]}"   # 12 abc
```

- Captures land in **`$SHED_REMATCH`** — the help pages say `BASH_REMATCH`, which is stale; `BASH_REMATCH` stays empty. A bare `$SHED_REMATCH` expands to **all** elements (see array deviations below).

## Variables & arrays — deviations from bash

- Bare `$arr` expands to **every element**; `${#arr}` is the **element count** (bash: `${arr[0]}` and the length of element 0). Quote deliberately: `"$arr"` joins all elements with `$IFS`' first char.
- Indexed arrays are **dense**: `arr=(a b); arr[5]=z` leaves 6 elements (gap filled empty); bash stays sparse. Use `declare -A` for arbitrary keys.
- No array slices — `${arr[1:]}` is a parse error.
- `${var: -5}` negative offsets need the space; negative length counts back from the end.
- `$PIPESTATUS[i]` holds every pipeline stage's status (independent of pipefail); `|&` pipes stdout+stderr.
- `break`/`continue [N]` leave `$?` at 0, not N — use `return`/`exit` to carry a status.
- `${...}` expansions never set `$?` — compare explicitly to branch on "did the pattern match".

## Pitfalls (verified on 0.49.1)

1. **`shed help` is TTY-only** — non-interactive calls fail with `Failed to open 'help'`. Read the `.txt` pages under `<pkg>/share/shed/help/` instead.
2. **Error reports don't name the script** — diagnostics head with `<unknown>:line:col` even for script files. Keep scripts small or bisect when a styled error appears.
3. **Parse-error recovery is inconsistent** — sometimes the script aborts (exit 1/2), sometimes shed reports the error and skips to the next statement and keeps going. Never assume; smoke-test.
4. **errexit is off by default** — unlike scripts trained on `set -e`, a failing command is silent unless you `set -e` or use `try`. Conversely, `try` bodies force errexit+pipefail on regardless of outer state.
5. **`$(...)` strips trailing newlines** — use `>@var` capture when bytes must round-trip (NUL included).
6. **`defer` captures eagerly** — values freeze at registration; wrap in `eval '...'` for lazy. Defers inside loop bodies fire per iteration.
7. **`>@var` captures die in forked bodies** — `( ... )` or any external command inside the group forks; capture at the stage, not inside its body.
8. **`<@name` re-reads from the start each evaluation** — infinite loops in `while` bodies; hold an `exec` descriptor instead.
9. **Regex groups**: unquoted `(` in `=~` is unreliable — parse error *or* silent no-match depending on the pattern (only literal groups like `^(abc)$` match); quoting the pattern makes it literal. Variable-indirection is the reliable form; captures are in `$SHED_REMATCH`, not `BASH_REMATCH` (docs stale).
10. **`printf %r` count goes in the width slot** — `%3r` repeats 3×; a trailing `3` after `%r` is literal text.
11. **`flog` level is positional** — `flog warn "msg"`, not `flog -l warn`; and `warn`/`info`/`debug`/`trace` are silently dropped unless `FLOG_LEVEL` is set (default shows `error` only).
12. **`thru -U/-F` need exactly one byte** — an empty delimiter is an `Invalid option` error; NUL delimiters **do work** via `$'\0'` (unlike bash, shed holds NUL in a word: `printf "a\000b" | thru -F $'\0' -U 1` → `b`, verified 0.49.1). External commands can't take a NUL argument (argv is NUL-terminated); builtins can.
13. **`read -q` without `-a` yields a scalar** — use `read -q -a arr` to decode fields into an array.
14. **`local` outside a function errors**; `export -f` doesn't exist — functions are visible to the shell itself; `declare -f name` inspects, `autoload` defers.
15. **shed doesn't source `/etc/profile`** — PATH additions (sudo wrappers at `/run/wrappers/bin`) live in the HM rc; don't assume interactive PATH in scripts.
16. **Allocated-fd variables outlive the descriptor** — `$fd` keeps its number after `exec {fd}>&-`; reads then fail with `Bad file descriptor`.
17. **`exit` inside a defer skips the rest of the defer stack** (deliberate hard stop; EXIT trap still runs).
18. Version drift: re-verify against `shed --version` after upgrades; the `compat` page is the authoritative extensions/deviations catalog.
19. **Standalone `split` is gone** — the help pages still show `split : "$PATH" | ...` examples, but it now raises `split has been replaced; use 'str split' instead`. The delimiter is a **flag**, not a positional: `str split -d : "$PATH"` (the bare `str split : "x:y"` form misbehaves).
20. **`defer` + pipes = panic or silent corruption (0.49.1)** — `defer` followed by any `$(... | ...)` panics (`ast.rs:138`) or executes the deferred body inside the substitution (its output lands in your variable, and cleanup like `rm -rf` runs early); even a bare `a | b` before a top-level defer can panic at exit. Use `trap cleanup EXIT` instead — verified unaffected.

## Reference

- In-shell: `shed help scripting`, `help builtin`, `help compat`, `help tips` (interactive only).
- Offline: `share/shed/help/*.txt` in the store package (re-resolve the path after rebuilds).
- Upstream: https://github.com/km-clay/shed — unreachable from king's network at writing time; prefer the installed pages.
- Repo examples to study: `agent-nix-rebuild.sh` (subcommand guard, rootless/root split), `rebuild.sh`, `modules/*/update-hashes.sh` (restore-on-failure pattern).

## xonsh fallback note

The xonsh→shed migration is complete (2026-12): every repo script runs on
shed. The old `.xsh` copies were removed (only `plasma-update.xsh` remains,
pending a shed port); xonsh remains installed as the `queen` user's login
shell and an emergency fallback. The earlier xonsh
scripting notes (no usable `$?`, `XONSH_SUBPROC_RAISE_ERROR` defaults,
`$(...)` keeps trailing newlines, write a bash shim for `"$@"`
pass-through) are not covered here — recover them from this file's git
history (`git show 8d9b560:home-manager/king/pi/skills/code/shell-scripting/SKILL.md`,
the last pre-rewrite commit) if an `.xsh` script ever resurfaces.

Failure semantics re-verified live on xonsh 0.25.0 (2026-12) — they are
**syntax-dependent**, which is the trap:

- A **bare failing command** in an `.xsh` script raises
  `subprocess.CalledProcessError` and aborts the script. This is why the
  old `rebuild.xsh` wrapped post-rebuild git housekeeping in
  `subprocess.run(..., check=False)` + manual `.returncode` checks — a
  flaky `git push` must not roll back a successful rebuild.
- **`!(false)` does NOT raise** — it returns an object with
  `.returncode = 1` and the script keeps going. Same logical operation,
  two different failure semantics, decided purely by which syntax you
  typed.
- `$(...)` captures stdout as a string; `!().stdout` is a `BytesIO`
  object (needs `.decode()`), not a string.
- The repo's only surviving `.xsh` (`plasma-update.xsh`) is **pure
  Python** — the only xonsh-isms are the shebang and `$HOME`; not one
  `!()`/`$()`. A new "xonsh" script here would be Python plus an extra
  runtime — prefer plain Python or shed unless there's a specific reason.