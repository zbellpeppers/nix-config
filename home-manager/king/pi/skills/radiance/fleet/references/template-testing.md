# Testing chat templates against the live server

Templates live in `hosts/king/ai/radiance/templates/`. To check whether one
works for a model, probe the OpenAI-compatible API on 127.0.0.1:8000
(`/v1/chat/completions`): plain chat, single tool call, multi-turn tool
result, thinking on/off. **Auth**: requests need `Authorization: Bearer` —
the key lives at `/run/agenix/radiance_api_key` (unauthenticated requests
401; verified on `/v1/embeddings` — `qwen3-embed`, 2560-dim, Dec 2026). In
bash, inline `$(cat /run/agenix/radiance_api_key)` at the point of use
(curl header) rather than `KEY=$(cat …)` — the assignment form gets masked
by the harness (ai-memory `gotchas/pi-harness-tool-quirks.md`).

**First-line tool for live probes**: `hosts/king/ai/radiance/tests/chat_template_battery.py`
(usage + probe list: `hosts/king/ai/radiance/tests/README.md`) — 12 probes
(plain/system/multi-turn, thinking on/off, single + parallel tool calls,
tool-result continuation, unicode echo, code fences, needle, arithmetic) with
automated checks (finish_reason sanity, raw-token-delimiter counts, invisible-char
scan, system-text leak) and a masking contract: every recorded string is
masked; raw response bodies are never written. Template A/B: per-probe
`prompt_tokens` in `responses.jsonl` is the render signature — swap the
override, reload, rerun, diff counts/finish/latency before reading prose.

Lessons:

- **Confirm the target model name with the user first.** `/v1/models` lists
  served IDs, but served set ≠ intended target (user correction: "the model
  is `qwen`, not `qwen4`").
- **Keep probes short**: small `max_tokens`, short timeout — a 180 s timeout
  on a reasoning probe is too long (user flagged it).
- **`/v1/embeddings` refuses batches above the admission cap (48 observed) as
  a whole**: HTTP 400 `input: batch of N exceeds this server's admission limit
  (at most 48); split it` — single-prompt requests are unaffected, so a client
  that embeds one text at a time never sees it. Chunk client-side; also retry
  transient 429 `admission queue is full; retry after 1s`. When an embedding
  client reports a generic "unreachable"/auth-style error, the true rejection
  reason is in `docker logs radiance` on the `refused` lines — check there
  before suspecting auth or reachability. (Dec 2026: pi's semantic-tool-search
  (removed 2026-12-12) + auto-recall extensions batched all ~158 tool
  descriptions in one request and died with 400; fixed by chunking at 48 —
  auto-recall's `PI_AR_EMBED_BATCH` remains.)
- **Thinking defaults to on** (`enable_thinking` defaults true in these
  templates): reasoning can eat the entire `max_tokens` budget →
  `finish_reason: "length"` with `tool_calls: null` — that's a budget
  artifact, not a broken template.
- To probe tools, disable thinking with
  `chat_template_kwargs: {"enable_thinking": false}` in the request —
  **not** inline markers like `the think_off special token`: the template's marker scan
  can miss a user-role message, and the marker then leaks a sentence of
  reasoning into the output.
- **Special tokens and think markers are "radioactive" to the agent** (user
  correction, Dec 2026): reproducing `<...>` special tokens or the plain-text
  think open/close markers in assistant output (or even discussing them inline)
  gets them stripped or treated as generation terminators — agent turns (pi
  runs on this fleet) die silently mid-task ("I think you stopped
  early"), and re-reading a template verbatim re-triggers it. Safe pipeline for
  template authoring/porting:
  1. Never type or echo raw tokens. Make a masked copy first
     (`re.sub(r'<\|([^<>|]*)\|>', lambda m: '<<'+m.group(1)+'>>', s)` →
     /tmp file) and read/inspect only the masked copy; report token *names*
     (safe ASCII) only, never bodies.
  2. Build edits with a generator script that extracts tokens/markers from the
     source template in memory and injects them into new code via
     `@OPEN@`/`@CLOSE@`-style placeholders; never hand-retype a token line.
     Derive plain-text think markers from the source too (e.g. regex on
     `think_completion = reasoning + '...'`), don't guess their shape.
  3. Assert match counts on every scripted replace (anchor + expected count) —
     substring collisions are easy (e.g. `effort ==` matching inside
     `reasoning_effort ==`); use a longer anchor like `if effort ==`.
  4. Verify with a token-parity check (new file's token set ⊆ source's) and a
     masked diff; mask any rendered output before printing — rendered templates
     contain raw tokens.
- **jinja2 smoke tests**: the base `python3` has no jinja2. Use
  `nix shell --impure --expr 'with import <nixpkgs> {}; python3.withPackages
  (ps: [ps.jinja2])' -c python3 <test>`. jinja2 3.1.6 (verified 2026-12) supports
  everything these templates use: namespace attribute assignment inside loops
  (`set ns.a = ns.a + i`), macros mutating a namespace defined before them,
  macros resolving variables `set` later in the template, the `boolean` test,
  and the `items` filter. Strip `{%- generation -%}`/`{%- endgeneration -%}`
  tags in the harness (they only carry loss-mask semantics, not text).
- **`override-chat-template` on a production entry is fine.** An earlier
  theory blamed an experimental override for `/v1/chat/completions`
  rejecting qwen; thorough testing (user correction, confirmed) showed the
  **base model** was the problem, not the template. Don't strip overrides
  as a reflex fix. Still wire candidate templates through a scratch entry
  first, and when a model misbehaves after a fleet edit, check the entry's
  `override-chat-template` — but suspect the container/base model before
  the jinja.
- **Custom template kwargs ride inside `chat_template_kwargs`, never at
  top level.** Top-level unknown request fields are silently dropped by
  radiance's request parser — only `reasoning_effort`/`reasoning`/`thinking`
  are special-cased (whitelist in `core/server/oai.cpp`, `parse_thinking`).
  A probe that seems to "fail" a template feature (e.g. a custom kwarg like
  `preserve_reasoning` or `auto_disable_thinking_with_tools` having no
  effect) may be a request-wiring bug, not a template bug — check the
  request shape against that parser before blaming the jinja.
- **A live template test on the serving model tests the agent itself.** If
  the agent session (pi) generates on the model whose
  `override-chat-template` you just rewired (e.g. your model id is `qwen`
  while editing the `qwen` entry), the fleet edit rewrites the agent's own
  chat template mid-session — flag this
  to the user first (user correction, Dec 2026: prefer a direct API probe
  over force-overriding your own template). Only wire it with explicit
  go-ahead; garbled agent replies after the reload are the pull-the-override
  signal; once testing is done remove the override line and reload so the
  engine returns to the bundled template (the running engine keeps the
  test template only until the next reload).


---

# Radioactive template authoring pipeline (deep detail)

Refines the masked-copy rules above; proven end-to-end building qwen4_testing_v3
(qwen4_main + harvested qwen4_testing_v2 features, Dec 2026).

## 1. Masking is not one regex

The single `re.sub(r'<\|([^<>|]*)\|>', ...)` mask leaves two hazards in the copy:

- **Unclosed open-prefix fragments** — inside escape macros' replace strings the literal
  open syntax without its close (e.g. the esc macro's first replace target) survives; it is
  still the hazardous adjacency.
- **ZWSP-split forms** — `<` + U+200B + `|` (the esc macro's escape payload) survives and
  reads as inert, but it is token syntax with a zero-width character inside.

A safe reader must: (a) replace every invisible codepoint (U+200B/200C/200D/2060/FEFF/00AD/
200E/200F) with a visible inert marker (e.g. the pair of angle-bracket glyphs with the code
point name); (b) mask complete tokens; (c) mask leftover open/close fragments with
marker-tolerant regexes; (d) mask plain-text think open/close tags; then (e) **verify
inertness before reading**: literal open/close adjacency counts == 0, invisible codepoint
count == 0, and every remaining angle-bracket form containing `think` is an inert mask or
comment text. Report token NAMES only. Byte-level scans apply to WRITTEN text
too: after writing token-shaped prose (even masked/ellipsis forms), scan the
file for delimiter adjacency + invisible codepoints before committing (a
docstring carrying a literal close-delimiter got caught this way, Dec 2026);
invisible characters in edit payloads also silently break exact-match edits —
construct patterns with `chr(0x200B)` and verify bytes with a hex dump,
never by eyeballing. Working scripts from the v3 build: `sanitize.py` /
`build_v3.py` / `smoke_v3.py` in /tmp/agents scratch (regenerate, don't rely on persistence).

## 2. esc x in-band marker interaction

Porting in-band marker scanning (v2-style) into a template whose `esc` macro escapes token
syntax in message data: `esc` runs inside `render_content`, BEFORE a marker scan would see
the text, so markers in data arrive ZWSP-escaped and a raw-literal `in` test misses them.
The strip macro must match BOTH raw and escaped marker literals. Derive the escaped prefix
from the source's esc replace chain in memory (verify it is `<` + U+200B + `|`); never type it.

## 3. Generator-build verification

- Assert every scripted replace: anchor uniqueness + expected count (substring collisions
  are easy — `effort ==` inside `reasoning_effort ==`).
- Token parity: the new file's token-name set == union of the sources' (nothing invented,
  nothing dropped).
- ZWSP census: expected count = esc payloads + escaped marker literals.
- Masked unified diff (base -> new), reviewed hunk-by-hunk BEFORE placement — this caught an
  f-string brace-escaping bug that emitted an invalid `-}{{-` tag join: in f-strings `{{{{`
  renders `{{` and `}}}}` renders `}}`; prefer plain concatenation for tag injection.
- Line-based surgery for regions containing token literals: locate lines by token-NAME
  predicates (safe ASCII), never by typing the literal.

## 4. jinja2 harness details

- Provide a `raise_exception` global (throws RuntimeError).
- jinja2 3.1.6 supports: namespace attr assignment in loops, macros mutating namespaces
  defined earlier, the `boolean` test, the `items` filter.
- `{% set %}` inside a top-level `{% if %}` leaks to the following template scope (the
  ladder pattern relies on this); inside `{% for %}` it does not — cross-scope mutation goes
  through namespace attributes (the marker pre-scan relies on this).
- **Esc assertions**: structural special tokens legitimately appear in EVERY rendered output
  (turn delimiters) — assert on data-borne sequences (token + sentinel suffix), not bare
  presence; and assert render-equality with the base template on the same input.

## 5. Smoke battery shape (16 tests; the ones that caught real bugs are marked *)

default byte-equivalence with the base template across marker-free conversations; lenient vs
strict effort; unified alias ladder; in-band markers (strip + pre-scan + later-turn marker);
marker strip with escaping off; tuned ladder rungs; truncation knobs; vision ids; reasoning
field aliases + precedence; preserve alias; auto-disable-with-tools (and marker overriding it,
last-write-wins); JSON-string tool args; *esc on/off parity with the base template;
[TOOL_REQUEST] suppression; terse placement; generation prompt open/close.
