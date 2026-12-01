# Xonsh Idioms (confirmed on xonsh 0.25)

Confirmed gotchas for porting bash/shed scripts to xonsh. Version-specific env-var names drift between docs and releases — verify against the installed source, not the docs: `xonsh --no-rc -c 'import xonsh, os; print(os.path.dirname(xonsh.__file__))'`.

## CLI flags

- `xonsh -n <script>` is `--no-execute`: it only parses and compiles, it does NOT run. Use it as the parse check; it exits non-zero on syntax errors. Running a probe that "succeeds" with zero output is this, not a silent success.
- Run a script without rc files: `xonsh --no-rc <script> args`. `-c` runs a single command and exits.

## Exit-status semantics (the biggest port trap)

- By default xonsh raises `subprocess.CalledProcessError` when the *final* command of a statement exits non-zero — that is bash `set -e`, and it is ON by default (`$XONSH_SUBPROC_RAISE_ERROR`). A bare `false` in a script raises.
- Porting a script with no `set -e`: set `$XONSH_SUBPROC_RAISE_ERROR = False` at the top and check `@.lastcmd.rtn` where the original checked exit codes. Otherwise a non-fatal failure (e.g. a `rsync` hiccup the original would have carried on past) kills the script with a traceback and skips any restore/cleanup logic.
- This user's rebuild drivers (rebuild.xsh, agent-nix-rebuild.xsh) use the other verified style: keep the default raise and wrap the main command in `try: ... except subprocess.CalledProcessError as e: sys.exit(e.returncode)`. When porting a sibling of an existing xonsh script, match the sibling's style.
- `$XONSH_SUBPROC_CMD_RAISE_ERROR` (default False) raises on *every* failing command, even inside `&&`/`||` chains — the `||` fallback never runs. Reserved for fail-fast scripts.
- `RAISE_SUBPROC_ERROR` is a deprecated alias that prints a DeprecationWarning; use the `XONSH_SUBPROC_*` names.
- `@error_raise` / `@error_ignore` scope raising to a single command; `@error_ignore` also suppresses the chain-result check.

## Capture vs raise

- `$(cmd)` → stdout as a string, but raises on non-zero exit.
- `!(cmd)` → a CompletedCommand with `.rtn` and `.out`; never raises. Use it for any command that can legitimately fail (e.g. `readlink -f` on a path that may not exist).
- `@.lastcmd.rtn` = exit code of the last RHS command; it is updated after every subprocess command.
- A bare subprocess command cannot appear in an `if` condition (`if ls:` is a parse error, "unexpected indent"). Run the command as its own statement, then branch on `@.lastcmd.rtn`.
- `$(cmd)` *captures* stdout into a string — a bare `$(cmd)` statement prints nothing (the captured value is discarded). To echo a command's output, `print($(...).rstrip())`.
- Bare subprocess stdout goes to fd 1 and bypasses Python's buffer, so it can flush *before* earlier `print()` calls and scramble order — route any display through `print()` (as above) to keep it ordered.

## Arguments and interpolation

- In a script: `$ARGS` is the full argv list (index 0 = script name); `$ARG1` is the first real argument (bash `$1` equivalent). So `rest = $ARGS[1:]`.
- In subprocess (RHS) mode, Python values go in with `@(...)`: `git commit -m @(msg)`. A list in `@()` splices its elements as separate arguments: `nixos-rebuild @(cmd) @(extra_flags) --log-format bar-with-logs`.
- A bare `$name` in RHS is an *environment variable* lookup, not a Python variable — always use `@()` for Python values.

## Bash-idiom mapping

- `trap fn EXIT` → `atexit.register(fn)` (fires on `sys.exit()`; register after creating the temp dir it cleans up).
- `read -r var` → `var = input("prompt: ")` (works with piped stdin).
- `set -u` → drop, no equivalent needed.
- `cd dir || exit 1` → `os.chdir` in a `try/except OSError: sys.exit(1)`.
- `cmd1 || cmd2`, `&&`, `2>/dev/null`, `> file`, single-quoted literals (no glob expansion) all work verbatim in RHS.
- sed backreferences get eaten: xonsh runs RHS strings through Python, so `\1` becomes octal `0x01` and `\(` is an invalid escape. Double them in the script — write `\\1`, `\\(` — so sed actually receives `\1`, `\(`. (Confirmed on xonsh 0.25; a lone `\1` silently produces a NUL-ish byte instead of the capture group.)
- Porting `cp src dst` → `shutil.copyfile(src, dst)`, not `shutil.copy`: `copy` also copies the *source* file's mode onto dst, so a read-only source (e.g. a tarball entry at 0444) turns dst read-only and breaks re-runs. `cp` preserves dst's existing mode, so `copyfile` is the faithful port.

## History DB (sqlite backend)

- With `$XONSH_HISTORY_BACKEND = 'sqlite'` in the rc, the DB is `~/.local/share/xonsh/xonsh-history.sqlite` (i.e. `$XONSH_DATA_DIR/xonsh-history.sqlite`).
- Path override is `$XONSH_HISTORY_SQLITE_FILE`. `XONSH_HIST_DB` does not exist in 0.25 — older docs are stale on this.

## Docs

- context7 library ID: `/xonsh/xonsh` (high reputation) — good for idioms and the bash-to-xsh mapping, but confirm version-specific details against the installed source before trusting them.
