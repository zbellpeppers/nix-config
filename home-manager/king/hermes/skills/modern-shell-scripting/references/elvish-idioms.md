# Elvish idioms (verified on 0.21.0)

These were confirmed by running probe scripts, not assumed. Re-verify against a different version before trusting.

## Arguments
- Top-level and function positional params `$1`/`$2` do not exist. Access CLI args via `$args`; count with `(count $args)`. Indexing is 0-based: the first arg is `$args[0]`, the remainder is `$args[1..]`.
- Inside a function, capture all args with `|@a|`, index them as `$a[0]`, and forward the whole list with `$@a`. Do not reach for `$1`.
- Equality in a condition is `if ($a = "x" or $b = "y") { }`; a bare command in condition position tests exit status: `if (somecmd) { }`.

## Lists
- Slicing is `$list[0..2]` (exclusive: indices 0,1) and `$list[0..=2]` (inclusive). A trailing bound means "to the end": `$args[1..]`.

## Variables
- Variable names may not contain hyphens. `$on-exit` is invalid — it parses as `$on - exit` — so do not assume a dash-named exit hook exists; find the real one in the docs.

## Input and exit
- `read:line` is not a bare top-level builtin (it resolves to "executable not found"); confirm its module/import and signature before use.
- The exit-cleanup hook is not `$on-exit`. Register cleanup via whatever mechanism the current version exposes — verify it by running, don't assert a name from memory.
