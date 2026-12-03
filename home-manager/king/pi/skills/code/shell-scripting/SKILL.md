---
name: shell-scripting
description: "Use when writing xonsh scripts: Python + subprocess mode."
---

# xonsh Shell Scripting

## When to Use

- Writing a new shell script that runs under `xonsh` (king's unified shell; root-level scripts use `#!/usr/bin/env xonsh`).
- Porting an existing bash/zsh/POSIX/shed script to xonsh.
- Reaching for xonsh's Python-embedded features: `@()` argument interpolation, `$(...)` capture, `execx`, `aliases`, xontribs.

Verified against xonsh 0.25.0 on king (live runs, plus the installed source in `/nix/store/.../python3.14-xonsh-0.25.0/`). xonsh is Python at its core: a script is Python code with subprocess-mode command lines spliced in. There is no POSIX baseline to fall back on — bash/zsh syntax is a porting source, not a target.

## Anatomy of a xonsh script

```python
#!/usr/bin/env xonsh
import os
import sys

if not sys.argv[1:]:
    print(f"usage: {sys.argv[0]} <file>...", file=sys.stderr)
    sys.exit(2)

for path in sys.argv[1:]:
    if not os.path.exists(path):
        print(f"{path}: not found", file=sys.stderr)
        sys.exit(1)

print($(ls @(path)))
```

- Shebang: `#!/usr/bin/env xonsh`. The binary resolves through the system profile; a hardcoded store path rots on every rebuild.
- Each line is either Python (the default) or a subprocess command. No `set -eu` equivalent exists; failure semantics come from env vars + `try/except` (below).
- `@()` interpolates a Python value into a command line; a list/tuple expands to multiple args; literal flags mix freely.
- Prompts: `input()`. Args: `sys.argv`. Exit: `sys.exit(N)`.

## Subprocess mode

```
sudo nixos-rebuild @(command) @(flags) --log-format bar-with-logs
```

- `@(expr)` — interpolate one argument (or a sequence of them).
- `$(...)` — capture stdout into a `str`. **Trailing newlines are preserved** (verified: `$(printf 'abc\n\n')` → `'abc\n\n'`); `.rstrip()` in Python when you want a clean scalar.
- There is no `!` marker in 0.25.0 — `!cmd` is a `SyntaxError`. `$` is the only subprocess marker.

## Failure semantics (this replaces `set -e`)

A failing command **raises `subprocess.CalledProcessError`** in scripts by default:

- `$XONSH_SUBPROC_RAISE_ERROR` (default **True**): raise when the *final* command of a logical chain (`cmd1 && cmd2` / `cmd1 || cmd2`) exits non-zero. A bare failing command is a one-command chain, so it raises.
- `$XONSH_SUBPROC_CMD_RAISE_ERROR` (default **False**): raise on *every* non-zero subprocess.

Idioms:

```python
# Safe zone: one fallible command, handle the failure
try:
    curl -fsSl @(url)
except subprocess.CalledProcessError as e:
    print(f"fetch failed: {e}")

# Never raise — e.g. housekeeping that must not abort a successful rebuild
subprocess.run(["git", "add", "."], cwd=repo, check=False)

# Opt a section out of chain-raise
$XONSH_SUBPROC_RAISE_ERROR = False
```

`$RAISE_SUBPROC_ERROR` is **deprecated** in 0.25.0 (renamed `XONSH_SUBPROC_CMD_RAISE_ERROR`); setting it emits a DeprecationWarning.

## Exit codes in scripts

There is **no usable `$?`**: it is a `SyntaxError` in Python expressions and is passed literally to the command in subprocess mode. `$LAST_RETURN_CODE` is updated **only during interactive use**, not in scripts (per its env-var docstring). Get status Python-side:

- `try/except subprocess.CalledProcessError as e: e.returncode`
- `subprocess.run([...], capture_output=True).returncode`
- A captured failure (`$(false)` with raise off) is just `''` — the code is not in the string.

## Aliases in scripts

Aliases work in scripts: assign a function to `aliases[...]` and call it by name.

```python
def extract(args):
    if not args:
        return
    tar xf @(args[0])
aliases["extract"] = extract
extract(["a.tar"])
```

String aliases (`aliases["ls"] = "eza -al"`) and `aliases.update({...})` are the rc-file idiom (see `home-manager/common/configs/xonsh/aliases.xsh`); function aliases are the script idiom.

## execx and xontribs

- `execx(code)` — run xonsh code from a string (e.g. `execx($(starship init xonsh))`).
- `xontrib load <name>` — load an extension. king's `rc.xsh` loads `vox` (directory jumping), `jedi` (autocomplete), and `direnv`.

## rc and interactive config

- rc file: `~/.config/xonsh/rc.xsh`, managed at `home-manager/common/configs/xonsh/` (rc.xsh + aliases.xsh).
- Interactive-only settings (`$XONSH_COLOR_STYLE`, `$AUTO_CD`, jedi settings) belong in the rc; a script must not depend on rc state — set what it needs itself.
- Clean run without rc interference: `xonsh --no-rc script.xsh args`.

## Verifying a script

```
xonsh check script.xsh        # syntax check without running
xonsh lint script.xsh         # flags unknown env vars & similar; exit 1 on findings
xonsh --no-rc script.xsh args # real run; check the exit status
```

`xonsh lint` catches things like unknown env-var names (it flagged `$RAISE_SUBPROC_ERROR` and suggested the renamed `$XONSH_SUBPROC_CMD_RAISE_ERROR`); both `check` and `lint` pass clean on `rebuild.xsh`.

## Pitfalls

- **`$?` does not work** — SyntaxError in Python, literal in subprocess mode (0.25.0, verified). Use try/except or `subprocess.run` for exit codes.
- **`LAST_RETURN_CODE` is interactive-only** — useless in scripts.
- **`$RAISE_SUBPROC_ERROR` is deprecated** — use `XONSH_SUBPROC_CMD_RAISE_ERROR`.
- **`$(...)` keeps trailing newlines** — strip in Python for clean scalars.
- **Failing subprocesses raise by default in scripts** — wrap fallible commands in `try/except` or use `check=False`; do not assume bash-style "fails silently, continues".
- **`cd` inside a function changes the script's cwd** (verified; `rebuild.xsh` relies on it) — restore with try/finally when it must not leak.
- **Interactive config is interactive** — scripts never lean on rc.xsh state.
- **There is no `"$@"` in xonsh** — in a xonsh script `"$@"` is a literal string, bare `$@` is a SyntaxError, and `args` is not defined in script scope (NameError; it only appears in the CLI help). Use `sys.argv[1:]` (interpolate with `@()`). For a POSIX-style pass-through wrapper (`exec target "$@"`), write a thin **bash**/`/bin/sh` shim, not a xonsh script (this is what the `agent-nix-rebuild` wrappers in `hosts/king/programs/default.nix` do).
- xonsh moves fast: re-verify against `xonsh --version` after upgrades; none of this is guaranteed by any POSIX conformance claim.

## Reference

- `help` in the REPL: Python `help` plus xonsh topics; the version-matched interactive reference.
- Authoritative installed source: the xonsh package in the Nix store (find it with `fd -H 'environ.py' /nix/store --path-glob '*xonsh*'`); env-var docstrings in `environ.py` are the spec for the `$XONSH_*` settings.
- Upstream docs: https://docs.xon.sh — unreachable from king's network at writing time; prefer the installed source.
