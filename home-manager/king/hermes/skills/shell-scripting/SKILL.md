---
name: shell-scripting
description: "Use when writing shed scripts: POSIX base, try/defer, SQR."
author: "Zachary Bell Peppers"
version: "1"
metadata:
  hermes:
    tags: [shell, shed, scripting]
    related_skills: [coding]
---

# shed Shell Scripting

## When to Use

- Writing a new shell script that runs under `shed` (king's unified shell; root-level scripts use `#!/usr/bin/env shed`).
- Porting an existing bash/zsh/POSIX script to shed.
- Reaching for shed-only extensions: `try`/`catch`, `defer`, `quote`/`unquote` (SQR), variable redirection, byte I/O, sockets/pipes.

Verified against shed 0.49.1 on king. shed is a POSIX shell at heart: it sources any POSIX-portable script. The extensions below are additive, not replacements.

## Anatomy of a shed script

```sh
#!/usr/bin/env shed
set -eu

usage() {
  printf 'usage: %s <file>...\n' "$0"
  exit 2
}
[ $# -ge 1 ] || usage

for file in "$@"; do
  [ -r "$file" ] || { printf '%s: not readable\n' "$file" >&2; exit 1; }
done
```

- Shebang: `#!/usr/bin/env shed`. The binary resolves through the per-user profile; a hardcoded store path rots on every rebuild.
- `set -eu` is the baseline (nounset + errexit); add `-o pipefail` when pipeline success matters.
- Quote every expansion; prefer `printf` over `echo` — echo's flag/escape behavior is a portability minefield (shed's `core.xpg_echo` shopt changes it).

## POSIX baseline

Standard POSIX shell works unchanged: functions, indexed and associative arrays, `$(( ))` arithmetic, `if`/`for`/`while`/`case`, pipelines, all redirections, `$?`/`$@`/`$*`, `set -eu`, `set -o pipefail`. Write the core of the script in portable POSIX; that keeps it readable by other shells and by shellcheck. Use the extensions below at the edges, where they remove real pain (error handling, cleanup, structured data, binary I/O).

## shed extensions

### `try` / `catch` — scoped failure handling

`try` runs a command with `set -e` and `set -o pipefail` temporarily forced on. If anything inside fails, control goes to the `catch` arm:

```sh
try
  curl -fsSl "$url" > artifact.tar.gz
  tar -xf artifact.tar.gz
catch "failed to fetch and extract artifact"
```

Catch-arm forms:
- `catch "msg"` — print the message, continue with `$?` = 0.
- `catch "msg"; do ... done` — print, then run the body.
- `catch; do ... done` — body only, no message.
- `catch` — no-op: a "safe zone" where one failing command doesn't need `|| true` under `set -e`.

On failure shed prints a rich diagnostic (source span, catch message as annotation) before the catch arm runs.

### `defer` — LIFO cleanup at scope exit

Registers a command to run when the current scope exits — on `return`, `exit`, `break`/`continue`, or (best-effort) on signal. Deferred commands fire most-recently-registered-first.

Scopes that hold a defer stack: function bodies, brace groups `{...}`, compound command bodies (`if`, `for`, ...), and the shell itself. In `for`/`while`/`until` each iteration is its own scope: a defer inside a loop fires at the end of that iteration, not when the loop finishes.

```sh
tmpdir=$(mktemp -d)
defer rm -rf "$tmpdir"
# ... work; cleanup runs at exit even on error ...
```

Sharp edges (all verified):
- **Arguments expand at registration, not execution.** `defer echo "$x"` freezes `$x`'s value at the moment `defer` runs. For lazy values use `defer eval 'echo "$x"'` — single quotes survive the freeze pass and `eval` re-expands at execution.
- **`exit` inside a deferred command is a hard stop**: it terminates the shell immediately and skips all remaining/outer-scope defers. The `EXIT` trap still runs.
- A failing defer body is reported to stderr but does not abort surrounding execution. Make cleanup failure fatal explicitly: `defer { cleanup || exit 1; }`.

### `quote` / `unquote` — Shell Quoted Records (SQR)

Packs arbitrary strings into a format that survives word splitting: fields separated by spaces outside quotes, records separated by newlines. `quote` applies minimal quoting (single quotes for whitespace/metachars, `$'...'` ANSI-C quotes for control bytes); `unquote` peels exactly one layer.

```sh
q=$(quote "a b" 'c$d' e)   # 'a b' 'c$d' e
unquote -v flat "$q"       # flat="a b c$d e" (space-joined scalar)
unquote -a arr "$q"        # arr=("a b" "c$d" "e")
unquote -0 "$q"            # NUL-separated: feeds find -print0 / xargs -0 / sort -z tooling
```

- Nesting composes: `$(quote ...)` around a field embeds a sub-record; one `unquote` unwinds one layer. Depth is schema the consumer knows, not self-describing — you can't generically parse an unknown shape the way you can JSON.
- Escaping compounds per level; keep nesting shallow.

### Variable redirection — lossless capture

`cmd >@var` / `cmd <@var` wire a command's stdout/stdin straight to/from a variable. Unlike `$(...)`, capture is lossless: trailing newlines are preserved, interior NULs are representable, and no subshell is spawned.

```sh
printf 'hello world\n' >@v    # $v keeps its trailing newline
thru <@v >@copy
```

### Byte operations

Raw binary streams with zero fork overhead: `thru` (byte throughput with limits: `--take N`, `--until pat`, `--once`), `seek <fd> <offset>`, `readint`/`writeint` (typed integers), `readfloat`/`writefloat`, `pack`/`unpack` (slice a byte stream into named fixed-width fields per a shared spec, e.g. `name=16 offset=4 +8 length=4`). `unpack` doubles as a while-condition (EOF at struct start → 1; EOF mid-struct → hard error). `+N` skips are padding: `pack` writes zeroes there.

### Sockets and pipes

`sock -U path fd` / `sock -t host -p port -v var` (client), `listen` + `accept` (server; `accept` serve mode forks a handler per connection with the connection on stdin/stdout), `poll` (multiplex many fds), `pipe -a p` (anonymous pipe fd pair, `$PIPE` by default).

- `poll` statuses: 0 = ready, 1 = timeout (benign), 2 = usage/runtime error (fatal). A descriptor usually reports `in hup` together on disconnect — check `hup` before treating `in` as data.
- Every path that closes a connection must drop it from the watch set first; polling a closed fd is a usage error (status 2) that kills the loop.
- Pipes are O_CLOEXEC by default (`-C` keeps them across exec). A reader blocks until the write end is closed — close it explicitly, or read a fixed amount with `thru -T N`.

## Pitfalls

- **`set -e` + `continue` in `for` loops is broken (0.49.1, verified)**: the loop dies at `done` with "Command returned non-zero exit status", even for `do true; done` with a `continue` branch. Under `set -e`, replace `continue` with an if/else whose skip branch is a `:` no-op.
- **Functions exiting via bare `return N` report failure under `set -e` (0.49.1, verified)**: even `return 0`. Avoid status-returning helper functions under `set -e`; inline the logic or end functions in a real command.

- **Guard every `cd`**: `cd dir || exit 1` — a failed cd leaves the script in the wrong directory and every later relative path silently hits the wrong files.
- **Aliases don't work in the script that defines them** (verified: `Not Found`). Use functions in scripts; aliases are an interactive feature.
- **`defer` freezes its arguments** — the top source of "cleanup used a stale value" bugs; reach for `defer eval '...'` when the value must be live at execution.
- **SQR depth is schema, not self-describing** — consumers must know the shape.
- **Interactive config is interactive**: `shopt`/rc files (shedrc, shed_profile, shedenv) shape interactive sessions. Scripts should set their own state explicitly (`set -eu`, `shopt set.*`) instead of relying on rc configuration.
- shed is experimental and moves fast: re-verify against `shed --version` after upgrades; extensions are not guaranteed by any POSIX conformance claim.

## In-shell documentation

`help` is a builtin hypertext pager over every builtin and feature: `help quote`, `help defer`, `help sock`, `help builtins`. Cross-references are navigable in the REPL — it is the authoritative, version-matched reference.

Static dump for agents: `~/nix-config/docs/shed/` — one plain-text file per help topic (`overview`, `scripting`, `builtin`, …). Generated by `docs/shed/gen.sh` (`shed --no-rc docs/shed/gen.sh`, topic list parsed from the overview page). Prefer reading the matching file there over driving the interactive pager; re-run the generator after a shed upgrade so the dump tracks the installed version.

## Verifying a script

```sh
shed --no-rc script.sh args   # clean run: no rc-file interference
./script.sh args              # shebang + exec-bit path
echo $?                       # always check the exit status
```

`--no-rc` skips shedrc/shed_profile/shedenv so the run reflects the script alone. shellcheck and bash-language-server were tried and reject shed extension syntax (`try`, `defer`, `> @var`) with false positives — the user's decision is to leave both off. Verification is running the script itself: run it, check the exit status.
