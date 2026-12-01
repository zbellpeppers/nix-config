---
name: nushell-scripting
description: "Use for nushell (.nu) scripts: args, try/catch, externals."
author: "Zachary Bell Peppers"
version: "1"
license: MIT
metadata:
  hermes:
    tags: [nushell, nu, scripting]
    related_skills: [coding, shell-scripting]
---

# Nushell (.nu) Scripting

## When to Use

- Writing a new script under nushell (`#!/usr/bin/env nu`, `rebuild.nu`-style).
- Porting a bash/shed/POSIX script to nushell.
- Nushell is installed per-user (`/etc/profiles/per-user/<user>/bin/nu`); lint with `nu-lint` (v1.9.x).
- This is NOT shed: do not use the `shell-scripting` skill here (its `try`/`defer`/SQR are shed-only).

Verified against nushell 0.117.0 (stable) + nu-lint 1.9.2 on king.

## Anatomy of a nushell script

```nushell
#!/usr/bin/env nu
def main [...rest: string] {
    let cmd = (if ($rest | is-empty) { "switch" } else { $rest.0 })
    print $cmd
}
```

- Shebang: `#!/usr/bin/env nu` (profile-resolved; never hardcode a store path).
- **nu auto-calls `def main`** with the script's CLI args. Do NOT call `main` yourself (it would run twice). Top-level code runs once before main.
- Args: there is no `$args`; use a rest param `def main [...rest: any]`. `$rest.0` is the first, `$rest | drop 1` the rest. Type rest as `any` if flags may appear.
- Print: `print` adds a newline; `print -e` goes to stderr; `print ""` is a blank line.

## The `--` flag separator (important)

nushell parses flags given after the script name as the script's OWN flags and errors on undeclared ones. To forward arbitrary flags to the script, they must follow a `--` separator:

```console
$ ./rebuild.nu test -- --profile dev -v     # works: main gets [test, --profile, dev, -v]
$ ./rebuild.nu test --profile dev           # ERROR: unknown flag profile
```

The `--` is stripped by nu before `main` sees it. Document this in the script header. (A leading `--` before the script, as in `nu -- script ...`, also works but the shebang can't inject it reliably, so require `--` after the command.)

## Native vs external commands

nushell has built-in `mkdir`, `cp`, `mv`, `rm`, etc. Their flags differ from coreutils — `mkdir -p` is a **parse error** (native mkdir has no `-p`). Force the external/coreutils binary with a leading `^`:

```nushell
^mkdir -p "$dir"     # coreutils, not the native builtin
^cp -a "$a" "$b"
^rm -rf "$tmp"
```

`readlink`, `id`, `mktemp`, `rsync`, `chown`, `git`, `nvd`, `nixos-rebuild`, `sudo` are NOT builtins → called as external automatically (no `^` needed, but `^` is harmless and explicit).

## try/catch and emulating defer

- An external command returning non-zero **throws** inside `try { } catch { |e| }`; the catch body runs. Outside `try`, a non-zero exit **aborts the script** with that code (no `set -e` needed — it's the default).
- nushell has **no `finally`/`defer`**. To clean up on every exit path, capture an outcome and run cleanup once after the try/catch:

```nushell
let ok = try { build; true } catch { |e| restore; false }
# ...post steps gated on $ok...
try { chown -R "$user" "$tmp"; ^rm -rf "$tmp" } catch { |e| }
if not $ok { exit 1 }
```

- Only wrap the CRITICAL step (the build) in the restore-triggering try. Post-build steps (flake.lock sync, git, diff) must be separate — a failure there should NOT undo a successful rebuild.
- `cd` changes directory and persists within the same function/scope but NOT across function calls; helpers `cd` within themselves.

## Key primitives

- Emptiness: `($list | is-empty)`, `($str | str trim | is-not-empty)`.
- List membership (there is NO bare `contains`): `($list | where $it == $val | is-empty)`.
- Interactive input: `input` reads a line from a TTY (fails on non-TTY stdin); prompt with `print` first.
- Spread a list into a command: `cmd ...$list`. Build arg lists with `[$a, ...$list, "--flag", "val"]`.
- String interp: `"hi $name"` / `"hi ($expr)"`; `+` concatenates strings.

## Pitfalls

- **No `contains` command** — use `where $it == $x | is-empty`. (nu-lint's parsed nushell version may NOT flag this; always runtime-test.)
- **nu-lint ≠ runtime**: lint uses a pinned nushell version and can miss real errors (e.g. unknown builtin flags). Verify by actually running the script.
- **Bare words in `( )` are external commands**: inside `if $x == boot` quote the literal (`"boot"`) or `boot` is treated as a command.
- **`input` needs a TTY** — it errors on pipes/redirects; fine for interactive use, tricky to test headless (drive with a pty).
- **`--wrapped` is not in stable builds** (0.117); don't rely on it.
- Nushell moves fast; re-verify against `nu --version` after upgrades.

## Verifying a script

```console
nu-lint script.nu          # 0 errors is the bar; warnings are style
nu --no-config-file -n script.nu --help   # parse check: shows `script.nu ...(rest)`
./script.nu args           # shebang + exec-bit path (the real invocation)
```

For side-effecting scripts, test with a **stub copy**: replace the heavy external commands (build, rsync, git, `input`) with `print`/`throw` stubs so you can exercise the success, failure, validation, and flag-forwarding paths without real consequences. Check exit codes with `$?` / `PIPESTATUS[0]`.
