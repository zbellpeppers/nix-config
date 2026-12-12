---
name: xonsh-scripting
description: "Use when writing or debugging xonsh scripts and config on king — xonsh is the shell being migrated to as king's unified shell. Trigger signals: '.xsh' script, 'xonsh', 'xontrib', 'CommandPipeline', '@error_ignore', '@error_raise', 'CalledProcessError', '$()' / '!()' capture, subprocess mode, '@()' interpolation, 'xonsh check/lint/format', 'XONSH_SUBPROC_RAISE_ERROR', jedi/vox/direnv xontrib, 'xonsh rc.xsh', porting a shed/bash script to xonsh, 'xontrib load' fails', 'auto-suggest', 'gray completion hints', 'completions stopped working', 'test xonsh interactively', 'fish-like suggestions', 'autosuggest not showing', 'complete_line', 'xonsh startup slow', 'make xonsh faster', 'xonsh startup benchmark'."
---

# xonsh Scripting

## When to Use

- Writing an xonsh script (`*.xsh`), an xonsh **rc** (`~/.config/xonsh/rc.xsh`), or a xontrib-backed workflow on king. **xonsh is king's unified shell** (shed fully removed 2026-12; all repo `*.sh` scripts have been ported).
- Porting a bash/POSIX/shed script to xonsh, or debugging one that misbehaves under xonsh.
- Reaching for xonsh's Python-in-shell model: `try`/`except`, comprehensions, `$(...)`/`!(...)` capture, the `aliases` dict, `@()` interpolation, command decorators (`@lines`, `@json`, `@path`), per-command error control (`@error_ignore`/`@error_raise`).

Verified against **xonsh 0.25.0** on king (live runs + the `docs/` shipped upstream, cross-checked via context7 `/xonsh/xonsh`). xonsh is a **Python** shell: a script is a Python file with subprocess-syntax extensions, so the whole Python stdlib is in scope. Syntax extensions make a script xonsh-specific — keep them where they earn their keep.

## Environment

- Binary: `xonsh` (system `programs.xonsh` + the `xonshWithXontribs` override used by the prewarmed screen/tmux/zellij wrappers and foot). Shebang: `#!/usr/bin/env xonsh`.
- Invocation: `xonsh script.xsh args...`, `xonsh -c 'code'`, `xonsh -n` (parse/compile only, no execute — the syntax check), `--no-rc`, `--rc RC...`, `-D VAR=*** `-st {best,ptk,rl,dumb}` (shell type), `--timings`, `--no-script-cache`, `--cache-everything`, `--save-origin-env`/`--load-origin-env`, `-l` (login), `-i` (force interactive).
- **Tooling subcommands** (shed has none of these): `xonsh check FILE...` (syntax errors without running, `-q`), `xonsh lint FILE...` (env-var typos, bad values, deprecated vars, unused imports; `--ignore XSH001,XSH101`), `xonsh format FILE...` (formatter; `--check`/`--diff` exit 1 if changes needed). Use these in place of a linter.
- rc files: xonsh sources `~/.config/xonsh/rc.xsh` (home-manager, `home-manager/common/configs/xonsh/default.nix` links `rc.xsh` + `aliases.xsh` via `xdg.configFile`) plus system dirs (`$XONSH_SYS_CONFIG_DIR`). **Both `xonsh script.xsh` and `xonsh -c` load the rc by default** — pass `--no-rc` for a hermetic run. An rc that errors (e.g. a failing `xontrib load`) is **non-fatal**: xonsh prints the error and keeps sourcing the rest of the rc, then runs your code.
- Script cache: `$XONSH_CACHE_SCRIPTS` is **True** by default — scripts compile to bytecode under `$XONSH_CACHE_DIR` (`~/.cache/xonsh`). `$XONSH_CACHE_EVERYTHING` is False. `--no-script-cache` disables.
- **Env isolation (critical):** xonsh keeps its own env (`XSH.env`, read/written as `$FOO`) **separate from `os.environ`** by default (`$UPDATE_OS_ENVIRON = False`). `$FOO = "x"` is visible to subprocesses (`echo $FOO` works) and to `$FOO`, but **not** to `os.environ`. Writing `os.environ["FOO"]="x"` is **not** visible as `$FOO`. Set `$UPDATE_OS_ENVIRON = True` to mirror xonsh-env writes into `os.environ`. There is **no `export` builtin** (see pitfalls).
- king xontribs are declared in one place — `modules/xonsh-xontribs.nix` — consumed by `programs.xonsh` (`hosts/king/programs/default.nix`) and by the `xonshWithXontribs` override (`hosts/king/packages/default.nix`, `home-manager/common/configs/foot/default.nix`). Edit that one file to change the installed xontrib set; rebuild to apply.

## Anatomy of a script

```xonsh
#!/usr/bin/env xonsh
# Python is the default mode; a line that looks like a command runs in subprocess mode.
import subprocess, sys, os

tmpdir = $(mktemp -d).strip()          # capture stdout as str
try:
    $(curl -fsSL @(url) -o @(tmpdir)/artifact)   # @() interpolates a Python value
except subprocess.CalledProcessError as e:
    print(f"fetch failed rc={e.returncode}", file=sys.stderr)
    sys.exit(1)

count = $(wc -l < @(tmpdir)/artifact).strip()    # redirect works in subprocess mode
print("lines:", count)
```

- `$?`, `&&`/`||`, `;`, `|`, `>`/`>>`/`2>`/`&>`, globs, and `$VAR`/`@(expr)` all work **in subprocess mode**. Python (`for`, `if`, `def`, comprehensions, `import`, f-strings) works **in Python mode**. xonsh decides per line; a bare name that is a Python builtin stays Python unless `$XONSH_BUILTINS_TO_CMD` is set (pitfall 12).
- `set -u`/`set -e`/`trap`/`local`/`getopts`/arrays/`[[ =~ ]]` **do not exist** — this is Python, not POSIX. Use `try`/`except`, `argparse`/manual `sys.argv`, `dict`/`list`, and `re`.
- Script args: `sys.argv` (`argv[0]` is the script path). Exit with `sys.exit(n)` or `exit(n)` → that status; a clean fall-through → 0; an **uncaught** exception → 1 (not the failing command's code).

## Subprocess invocation forms

| Form | Returns | Raises on non-zero? | Notes |
|---|---|---|---|
| `cmd` (bare) | runs, prints to tty | **yes** | the everyday form |
| `$(cmd)` | `str` of stdout (or list with `$XONSH_SUBPROC_OUTPUT_FORMAT='list_lines'`) | **yes** | simplest capture; strips trailing NL on single-line output (pitfall 6) |
| `$[cmd]` | captured value | **yes** | variant of `$()` |
| `![cmd]` | `HiddenCommandPipeline` | **yes** | capture that still echoes |
| `!(cmd)` | `CommandPipeline` object | **no — the only exemption** | non-blocking, terminal-detached; full control (pitfalls 7–9) |

`@$(cmd)` / `@$[cmd]` inject the captured text into an enclosing subprocess command.

## Error handling — the headline shed→xonsh difference

**xonsh raises on failure by default; shed continues silently.** `$XONSH_SUBPROC_RAISE_ERROR` is **True**, so a standalone failing command (bare, `$(...)`, `$[...]`, `![...]`) raises `subprocess.CalledProcessError` and aborts the script. This is the single most important thing to internalize when coming from shed (where errexit is off).

```xonsh
import subprocess

# 1. catch it, Python-style
try:
    $(mount @(dev) @(target))
except subprocess.CalledProcessError as e:
    print(f"mount failed rc={e.returncode} cmd={e.cmd}", file=sys.stderr)

# 2. opt out globally -> shed-like "keep going on failure"
$XONSH_SUBPROC_RAISE_ERROR = False
$(false)            # no longer raises; script continues
$XONSH_SUBPROC_RAISE_ERROR = True

# 3. per-command control (aliases @error_ignore / @error_raise)
@error_ignore ls /may-not-exist      # never raises for this command
@error_raise  true                   # always raises (even mid-chain)

# 4. !(...) never raises — you own the error handling
p = !(false)
if p.rtn != 0:                       # .rtn / .returncode blocks until done
    print("failed", p.rtn)
```

- The raised type is `subprocess.CalledProcessError` (`.returncode`, `.cmd`, `.output`, `.stderr`). `XonshCalledProcessError` exists but the documented catch target is `subprocess.CalledProcessError`.
- `$XONSH_SUBPROC_CMD_RAISE_ERROR` is **False** by default: xonsh does *not* raise on every individual command — only on the **final** pipeline of a standalone statement / `&&`/`||` chain. So `ls nono || echo ok` does not raise (the `|| echo ok` succeeds), but a bare `ls nono` does.
- `&&`/`||` short-circuit on returncode like a shell; the chain's final result decides whether to raise.

## Capture, pipelines, and the CommandPipeline

```xonsh
s = $(printf "hello\n")        # -> 'hello'  (str; single-line trailing NL stripped)

p = !(printf "a\nb\n")         # CommandPipeline, NON-blocking, returns immediately
p.rtn                          # blocks until the process finishes, then the exit code
p.output                       # stdout as str  (forces ending; '' if not finished yet)
p.out                          # alias that forces ending
p.end()                        # explicitly block until done
p.lines                        # list of stdout lines (each keeps its '\n')
list(p)                        # iterate stdout lines
p.stdout / p.stderr            # BytesIO — one-shot; reading twice raises ValueError
p.returncode / p.pid / p.args  # exit code / pid / argv
bool(p)                        # True iff returncode == 0
```

- **`!()` is non-blocking and detaches the terminal.** It is for **non-interactive** tools only. `!(ls | fzf)` or `!(python -c "input()")` will be suspended by the OS — use `$(...)`, `$[...]`, or `![...]` for anything interactive.
- `.output`/`.lines`/`.stdout` can read **empty** until the pipeline has completed; touch `.rtn`/`.returncode`/`.out` or call `.end()` first (pitfall 8). `.stdout` is a one-shot `BytesIO`.
- Piping and redirection inside subprocess mode: `cmd1 | cmd2`, `cmd > file`, `cmd >> file`, `cmd 2> file`, `cmd &> file`. **`>&2` (fd-to-fd redirect) is a syntax error** — there is no `>&2`; redirect to a file with `2>`/`&>` instead, or capture with `!(...)` and read `.stderr`.
- `$XONSH_SUBPROC_OUTPUT_FORMAT`: `'stream_lines'` (default) → `$(...)` returns `str`; `'list_lines'` → returns a **list of lines**.

### Command decorators (prefix form: `@dec cmd args`)

`@lines` (list of lines), `@json`/`@jsonl`/`@toml`/`@xml`/`@yaml` (parse structured output — need the matching Python lib), `@path`/`@paths` (output → `pathlib.Path`), `@stream`/`@thread`/`@unthread` (streaming / threading control). Example: `@($(json := @json curl -s ...))` or `$(@lines printf "a\nb\n")` → `['a','b']`.

## Interpolation, quoting, and env expansion (subprocess mode)

- `$VAR` / `${VAR}` inside a subprocess command expands the **environment** variable (governed by `$EXPAND_ENV_VARS`, default True). `print("my home is $HOME")` in **Python** mode does *not* expand (it's a literal); `echo "my home is $HOME"` in **subprocess** mode does.
- `@(expr)` evaluates a **Python** expression and injects the result. `@(msg)` where `msg` contains a real newline injects the newline. A list/tuple `@()` **expands to multiple arguments**; two `@()` lists take the cross product (`echo @(['a','b']):@('x','y')` → `a:x a:y b:x b:y`).
- `@!(expr)` injects the **literal source text** (no evaluation): `echo @!(2+2)` → `2+2`, whereas `echo @(2+2)` → `4`.
- Quoting: `'...'` and `"..."` both pass contents as a single argument and strip special chars. Wrap any token that collides with xonsh syntax (`echo '${'`). To force a `$HOME`-looking string to stay literal, wrap it in `@(...)`: `echo @("my home is $HOME")` → prints `$HOME` unexpanded.
- **`\n` inside quotes is a literal backslash-n**, not a newline (same as bash). To emit real newlines: `printf "%s\n" x y` (printf interprets `\n` in the format), or interpolate a Python string via `@(msg)`.
- **ANSI-C `$'...'` quoting is NOT supported** — `$'a\nb'` is passed through literally (pitfall 4).

## Aliases and commands

```xonsh
aliases['ll'] = ['ls', '-la']          # list form (no shell quoting needed)
aliases['g']  = 'git status -sb'       # string form
aliases['find-big'] = lambda ctx: ...  # callable alias (Python)
aliases |= {'gp': ['git','pull'], 'gco': 'git checkout'}
del aliases['banana']
```

- Useful builtins/aliases: `cd`, `source FILE`, `exec`/`execx`, `xexec`, `xonfig`, `xontrib`, `jobs`/`fg`/`bg`/`disown`, `which`, `showcmd`, `history`, `dirs`/`pushd`/`popd`, `timeit`, `trace`, `xpython`, `xpip`, `@error_ignore`, `@error_raise`, and the decorators above.
- `source FILE.xsh` runs a file in the current namespace; `execx($(cmd))` executes a command's **output as xonsh code** (this is how `rc.xsh` loads `$(starship init xonsh)` and `$(zoxide init xonsh)`).
- Command lookup is cached (`$ENABLE_COMMANDS_CACHE = True`, `CommandsCache`, invalidated asynchronously). There is **no `rehash`/`hash` builtin** — a newly installed binary is picked up when the cache next refreshes (or restart the shell).
- `$XONSH_BUILTINS_TO_CMD` (default False): when True, Python-builtin names (`dir`, `type`, `zip`, `id -a`) run as the matching command instead of evaluating as Python.

## Xontribs

- `xontrib load NAME` / `xontrib unload NAME` / `xontrib list` (list shows loaded vs not-loaded). **`NAME` is the module name with underscores, not the PyPI hyphenated name** — `xontrib load jedi`, `xontrib load fish_completer`, not `fish-completer` (pitfall 1).
- king's set lives in `modules/xonsh-xontribs.nix`: **vox** (Python venv manager), **jedi** (Jedi-based Python completer), **direnv**. The `coreutils` xontrib (Python `echo`/`cat`/`pwd`/…) and `autovox`/`voxapi` also ship.
- **jedi** (the completion xontrib king is switching to from fish-completer): packaged as `xonsh.xontribs.xontrib-jedi` (0.2.0); add it to `xonsh-xontribs.nix`, then `xontrib load jedi` in `rc.xsh`. Tunables already referenced in king's rc: `$XONTRIB_JEDI_FUZZY`, `$XONTRIB_JEDI_CASE_SENSITIVE`.
- `xontrib list` enumerates what's installed **in the running env only** — a xontrib present in nixpkgs but not in the active `extraPackages` set will show as missing and `xontrib load` will fail.

## Pitfalls (verified on 0.25.0)

1. **`xontrib load <hyphen-name>` fails** — "enabled but not installed". Use the underscore module name (`fish_completer`, `jedi`, `vox`, `direnv`). king's `rc.xsh` currently has `xontrib load fish-completer`, which errors on **every** shell/script start (non-fatal, but noisy) because the running env has `jedi`, not `fish_completer`. Switching to `xontrib load jedi` clears it.
2. **Raises on failure by default** — `$XONSH_SUBPROC_RAISE_ERROR=True` aborts the script on a failing command (opposite of shed's silent continue). Set it False for shed-like behavior, or wrap in `try`/`except subprocess.CalledProcessError`, or use `@error_ignore`/`!(...)`.
3. **No heredocs** — `<<EOF ... EOF` is a `SyntaxError`. Build multi-line input with `@(python_string)` interpolation or `printf`, or feed stdin from a file.
4. **No ANSI-C `$'...'` quoting** — `$'a\nb'` is literal. Use `printf` (interprets `\n` in the format) or `@()`-interpolate a Python string containing `chr(10)`/`\n`.
5. **`\n` in quotes is literal** — `echo 'a\nb'` prints `a\nb`. Only `printf`'s *format* interprets escapes; `@()` injects real control chars.
6. **`$(cmd)` trailing-newline handling is inconsistent** — single-line output has its trailing NL stripped (`$(echo hi)` → `'hi'`), multi-line keeps it (`$(printf "a\nb\n")` → `'a\nb\n'`). It is **not byte-exact** (shed's `>@var` is). `.strip()`/`.rstrip()` deliberately, or use `!(cmd).output`, when the exact bytes matter. No NUL-safety guarantee like shed's capture.
7. **`$(false)` raises; `!(false)` does not** — `!(...)` is the only subprocess form exempt from raise-on-fail. Don't reach for `$(...)` when you intend to inspect the exit code yourself.
8. **CommandPipeline reads empty until complete** — `!(cmd).output`/`.lines`/`.stdout` can be `''`/`[]` if accessed before the process finishes. Touch `.rtn`/`.returncode`/`.out` or call `.end()` first. `.stdout`/`.stderr` are one-shot `BytesIO` (second `.read()` → `ValueError: I/O operation on closed file`).
9. **`!()` detaches the terminal** — non-blocking and for non-interactive tools only; `!(ls | fzf)` / `!(... input())` get suspended by the OS. Use `$(...)`/`$[...]`/`![...]` for interactive commands.
10. **xonsh env ≠ `os.environ`** — `$FOO=x` sets `XSH.env` (subprocesses see `$FOO`), not `os.environ`; `os.environ[...]` writes aren't seen as `$FOO`. Bridge with `$UPDATE_OS_ENVIRON = True` (xonsh→os.environ) or set both explicitly. `$UPDATE_OS_ENVIRON` mirrors only writes made **after** it takes effect — a `$FOO=x` set earlier (in the rc, or earlier in a probe) never reaches `os.environ` (verified by probe, Dec 2026: same write, reordered, flipped None→mirrored).
11. **No `export`, no `rehash`/`hash`** — use `$FOO=x` (xonsh env) or `os.environ`; the CommandsCache invalidates asynchronously, so a just-installed binary may not resolve until refresh/restart.
12. **Python builtins shadow commands** — with `$XONSH_BUILTINS_TO_CMD=False` (default), a bare `dir`/`type`/`zip` evaluates as Python and `id -a` parses as the BinOp `id - a`. Set `$XONSH_BUILTINS_TO_CMD = True` to run them as commands.
13. **`>&2` is a syntax error** — no fd-to-fd redirection; use `2>`/`&>` to a file or capture with `!(...)`.
14. **Scripts and `-c` source the rc** — `xonsh script.xsh` and `xonsh -c` load `~/.config/xonsh/rc.xsh` by default, so a broken rc line prints errors into every run. Use `--no-rc` for hermetic scripts/CI; keep scripts independent of rc state (PATH, aliases, `$OS`).
15. **`echo`/`cat`/`pwd` are external by default** — the Python `coreutils` xontrib is not loaded unless you `xontrib load coreutils`; otherwise these resolve to `/run/current-system/sw/bin/*`. Don't assume a builtin `echo`.
16. **Version drift** — re-verify against `xonsh --version` after upgrades; the raise/decorator semantics (`XONSH_SUBPROC_*`, `@error_*`) and the `xonsh check/lint/format` subcommands are the load-bearing pieces to re-check.
17. **Unquoted `#` in a subprocess token starts a comment** — a bare `.#flake-attr` (e.g. `$(nix eval .#nixosConfigurations…)` or `$(nix build --print-out-paths .#nixosConfigurations.king…)`) breaks parsing with a *misleading* `SyntaxError: code: (` pointing at the line AFTER the bad token. Quote the whole token: `$(nix build ".#nixosConfigurations.king.config.system.build.toplevel")` (verified with minimal repros, Dec 2026 — nix-config scripts pass `.#` attrs constantly, so this is the common case).
18. **`xonsh format` can corrupt literal args adjacent to `@()` expansions** — observed: `sudo nixos-rebuild @(command) @(flags) --log-format bar-with-logs` was reformatted to `bar-with -logs` (a space injected at an expansion boundary; 0.25.0, Dec 2026). Never apply `xonsh format` output blindly — review its diff, and verify real interpolation behavior with a harmless probe instead (`xonsh --no-rc -c 'cmd="switch"; print($(echo @(cmd) --log-format bar-with-logs))'`). `xonsh check`/`lint` are the trustworthy validators.

## Porting an existing `*.sh` script

Procedure verified on the Dec 2026 shed→xonsh cutover (`rebuild.sh`,
`agent-rebuild.sh`, `plasma-update.sh` → `.xsh`):

1. **Port the current `.sh`, not the old `.xsh` in git history** — the `.sh`
   may carry newer fixes/paths than the deleted predecessor (observed:
   `rebuild.sh` had the `aa66edcd` nvd-diff fix the old `rebuild.xsh` lacked;
   the old `plasma-update.xsh` predated the `plasma/` subdir move). Check
   history first: `git log --all --oneline --diff-filter=D -- <old>` then
   `git show <del>^:<old>` — compare, don't assume the `.xsh` is ahead.
2. Validate with `xonsh check` + `xonsh lint`, then probe the tricky
   constructs hermetically (`xonsh --no-rc -c`): expansions, captures, and
   `.#` attrs (pitfalls 17–18). Don't trust `xonsh format` output.
3. Smoke-run for real where safe (rootless builds, idempotent dumps) and
   `git diff` any generated artifact — a live regeneration run is the
   strongest port test. Suspicious output? Run the upstream tool directly
   first to separate port bugs from environment causes (e.g. a config
   dumper run outside its target session dumps an empty skeleton).
4. Sweep references in the same change: aliases (`configs/xonsh/aliases.xsh`),
   `INDEX.md`, `README.md`, `AGENTS.md`, skills.
   Watch for **substring collisions between sibling names**: `\brebuild\.sh`
   also matches inside `agent-rebuild.sh` (`-` is a word boundary), so a
   plain sweep renames the wrong script — use a negative lookbehind
   (`perl -pi -e 's/(?<!agent-)\brebuild\.sh\b/rebuild.xsh/g'`, or the same
   pattern with `rg --pcre2`) and re-grep the old name afterwards.
5. `git rm` the old script; `chmod +x` + `git update-index --chmod=+x` the
   new one. Stage per skill `generate-git-commit` — one bogus pathspec makes
   `git add` stage nothing at all; verify the staged list.

## Probing the interactive shell (completions, prompts, rc effects)

- "Completion" is two distinct features — ask which the user means before
  debugging (Dec 2026: user's "completions" was the gray inline hint, not
  tab completion):
  - **Gray inline auto-suggest**: prompt_toolkit `AutoSuggestFromHistory`
    (history-fed; wired in `shells/ptk_shell/__init__.py`), gated by
    `$XONSH_PROMPT_AUTO_SUGGEST` (default True). `$AUTO_SUGGEST_IN_COMPLETIONS`
    only controls whether Tab accepts the suggestion — it does not toggle the
    gray hint. The suggestion *source* is hardcoded to history — no env var
    switches it to path/engine suggestions; king extends it with the
    self-maintained `xontrib-engine-autosuggest` (`modules/xontrib-engine-autosuggest/`,
    loaded in `rc.xsh`): history first, xonsh completion-engine fallback.
  - **Tab completion**: the completer/xontrib path (jedi, fish_completer…).
- **Pipe mode never runs the completer** (`printf 'cd D\t' | xonsh -i` proves
  nothing). The reliable pty probe from an agent session is tmux (not on
  king; supply via `nix-shell -p tmux`):
  `tmux -f /dev/null new-session -d -s probe -x 100 -y 30 /run/current-system/sw/bin/xonsh`
  → `tmux send-keys -t probe "cd D"` → `tmux capture-pane -t probe -p` to read
  the rendered screen → `tmux kill-session -t probe`. (pexpect pty spawns of
  the PTK prompt were flaky in Dec 2026 tests; tmux capture-pane is the
  method of record.)
- **Reproduce the user's real terminal env**, never a hand-built stripped one:
  parse `/proc/<live-shell-pid>/environ`. A stripped PATH (missing
  `/etc/profiles/per-user/zachary/bin`) breaks starship and rc-dependent
  wiring — a failure your harness invented that the user never sees.
- **Live shells and zellij sessions outlive rebuilds**: xonsh processes
  started before a rebuild keep the old env/config; restart the shell before
  testing rc changes. Stale zellij panes persist too (`zellij ls` shows them;
  a removed prewarmed setup left a `xonsh_sess_reserve` session behind).
- Inspect history backends directly: sqlite `~/.local/share/xonsh/xonsh-history.sqlite`
  (table `xonsh_history`); json `~/.local/share/xonsh/history_json/xonsh-<uuid>.json`
  (`data.cmds`).
- **Test xontrib changes before a rebuild with an rc override**: the deployed
  rc.xsh is a store symlink (repo edits don't reach it until activation), and
  the running shell has already captured its suggester at `cmdloop` start —
  monkey-patching from a live shell or from `xonsh -c` won't affect the probe
  shell. Launch the probe with `XONSHRC=/tmp/test_rc.xsh` (a file whose only
  line is `xontrib load <name>`) plus `PYTHONPATH` pointing at a scratch
  site-packages copy, so the xontrib loads before `cmdloop` starts. Note the
  override rc also replaces the user prompt (plain xonsh `@` prompt, no
  starship) — adjust capture greps accordingly.
- **Programmatic completion queries**: `Completer.complete()` silently returns
  nothing unless you pass `multiline_text` + `cursor_index` (or a pre-parsed
  `completion_context`) — it builds the completion context from those, and with
  neither it returns empty. Use the `Completer.complete_line(text)` wrapper,
  which constructs the context itself (cursor at end of line). The live shell
  exposes the completer as `XSH.shell.pt_completer`. Verified xonsh 0.25.0
  while building `xontrib-engine-autosuggest`.
- **Engine-fallback probes must avoid history prefixes**: if any history entry
  starts with the typed text (e.g. typed `cd D`, history has `cd Doc`), the
  history suggester short-circuits and the engine path never runs. Pick a
  prefix absent from history (or clear history) when testing the fallback.
- **When an instrumented code path logs nothing**, suspect the code never ran
  (stale store copy, pre-captured object) before suspecting logic bugs — prove
  the patch is live in-process (e.g. `import xonsh.shells.ptk_shell as m;
  print(m.AutoSuggestFromHistory.__name__)`) and that the entry point fires.

### Benchmarking xonsh startup (hermetic)

- `xonsh --timings -c exit` prints **nothing useful** in `-c` mode (only the
  result repr) — wall-clock subprocess timing is the method of record.
- Procedure (verified Dec 2026, xonsh 0.25.0):
  1. Take the user's **real PATH** from a live xonsh —
     `tr '\0' '\n' < /proc/$(pgrep -x xonsh | head -1)/environ | rg '^PATH=' | cut -d= -f2-`
     (the agent session's PATH is wrong; see the /proc bullet above).
  2. Isolate **`XDG_CACHE_HOME`** to a scratch dir under `/tmp/agents/` so
     priming/warm runs never touch the real `~/.cache/xonsh`.
  3. Env-var overrides (`COMMANDS_CACHE_SAVE_INTERMEDIATE=True` etc.) can be
     passed as plain **OS env vars** — xonsh parses them to the right types
     (bools included).
  4. Commands-cache file: `$XONSH_CACHE_DIR/path-commands-cache.json` —
     written **only** when the var is truthy **and** a command lookup
     happens (the rc's `$(starship init xonsh)` triggers it; a bare
     `--no-rc -c 'print()'` never writes it). Validity is **per-PATH-dir
     mtime**: warm runs skip the `executables_in()` scans; after a rebuild
     touching PATH dirs, exactly those dirs rescan once.
  5. Time each `xonsh -c exit` subprocess run with `time.perf_counter()`;
     **median of ~12 after warmup**. `-c exit` skips a few ms of PTY init —
     constant across variants, so deltas stay valid; state the warm-page-cache
     caveat (cold-boot scans cost more).
- Baseline for king (Dec 2026): ~365 ms total, **rc ~250 ms dominates**
  (xontrib imports: engine_autosuggest ~44, jedi ~35, direnv ~7 ms);
  commands-cache persistence saves only ~12 ms (3.4%). Measured numbers +
  caveats: ai-memory page `notes/xonsh-startup-profile-king.md`.

## Verification

- Syntax/lint a script: `xonsh check script.xsh`, `xonsh lint script.xsh`.
  `xonsh format --check script.xsh` is fine as a signal, but review its
  diffs before applying (pitfall 18).
- Hermetic smoke test: `xonsh --no-rc -c '<code>'` (bypasses rc); `xonsh -n script.xsh` to parse without executing.
- Inspect the live shell: `xontrib list` (loaded xontribs), `xonsh --timings` (startup — silent in `-c` mode; use "Benchmarking xonsh startup" above), `xonfig` (config summary).
- After changing `modules/xonsh-xontribs.nix` or the HM `rc.xsh`/`aliases.xsh`: rebuild (skill `nix-rebuild`), then start a fresh xonsh and confirm `xontrib list` shows the intended set with no "not installed" errors.

## Reference

- Upstream docs (authoritative for syntax/semantics): https://xon.sh — `docs/subprocess.rst`, `docs/error_handling.rst`, `docs/tutorial.rst`, `docs/macros.rst` (also reachable via context7 `/xonsh/xonsh`).
- king wiring: `modules/xonsh-xontribs.nix` (xontrib set), `hosts/king/programs/default.nix` (`programs.xonsh`), `home-manager/common/configs/xonsh/{rc.xsh,aliases.xsh}` (interactive config), `modules/xonsh-prewarmed/` + `hosts/king/packages/default.nix` (fast-launch wrappers, `xonshWithXontribs`).
- Sibling skill: `shed-old-shell-scripting` (archived shed reference, `archive/shed-old-shell-scripting/SKILL.md`) — all repo `*.sh` scripts have been ported to xonsh; the archived skill covers shed syntax only if legacy material resurfaces.