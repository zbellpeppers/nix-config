---
name: pi-extension-dev
description: "Author, wire, and verify in-repo TypeScript pi extensions (pi/extensions/*/index.ts) — settle-time gates/nudges, state durability, TS load verification, API-seam probing. Trigger signals: 'write a pi extension', 'in-repo extension', 'extension not firing', 'pi-web extension state reset', 'extension double-fires', 'verify a TS extension', 'session_start reason', 'before_agent_start system prompt', 'extension sibling files', 'home.file .source directory', 'node --check ts', 'self-review extension'."
---

# pi-extension-dev

Authoring and verifying in-repo (TypeScript) pi extensions — the ones under
`home-manager/king/pi/extensions/<name>/`. For where pi's config files live
and how to wire/rebuild them, skill `pi-config`; for tool exposure/tiering and
description overrides, skill `pi-mcp`.

## When to Use

- Writing or modifying an in-repo extension (`pi/extensions/*/index.ts`),
  especially a settle-time gate/nudge extension (self-review, commit nudge).
- An in-repo extension "never fires", resets its state between turns, or
  double-fires on reload.
- Verifying a TS extension parses/loads before a rebuild.
- Probing an extension-API seam before building on it.

## State & lifecycle

- **pi-web recreates extension instances per run** — module-level in-memory
  state (Maps/Sets on the extension closure) does NOT survive between
  settles/turns; an anti-spam guard built that way silently resets and can
  cause feedback loops (a nudge → reply → nudge chain). Make guard state
  durable by writing it into the session branch itself (embed a marker/hash
  in the emitted `custom_message` entries and scan the branch backwards to
  recover it).
- **Completion/trigger lookback scans must be bounded by the last triggered
  action**: only count assistant messages newer than the last nudge/action,
  or the reply-to-that-action re-matches the trigger.
- **Exclude a gate's own continuation region from every other gate**: turns
  between a nudge's marker entry and the next user message are that gate's
  output — another gate counting them (interval counts, completion scans)
  lets a nudge's own reply advance or trigger it. Bound the region by the
  marker's `customType`. When two extensions must interpret each other's
  branch markers, prefer folding them into one extension: a shared internal
  constant beats a cross-file contract that breaks silently on rename.
- A turn often ends on a **tool-call-only assistant message** (no text) —
  completion phrasing sits in the message before it; skip empty-text messages
  when scanning.
- Wrap the handler in try/catch and return silently — a broken gate must never
  disturb the session.
- **No subagent discriminator exists on `ExtensionContext`** (verified pi
  1.10.0) — `ctx.isSubagentInfo()` was a phantom API; a `typeof` guard on it
  silently never fires. Detect child sessions by the env pi-background-tasks
  sets on the child process instead: `PI_BG_DELEGATE_TASK_ID` (delegate
  children; `isolated` mode runs `--no-extensions` and never loads you at
  all) or `PI_FUSION_SOURCE_POLICY_PATH` (fusion children). Tools that
  resolve a path from cwd must use `ctx.cwd`, never `process.cwd()` —
  pi-web runs pi in-process via the SDK, so `process.cwd()` is the
  server's cwd, not the session's (skill-search bug, fixed 2026-12-19).
- **`session_start` event payload**: `event.reason` is
  `"startup"|"reload"|"new"|"resume"|"fork"`; `event.previousSessionFile` is
  present for new/resume/fork; current session via
  `ctx.sessionManager.getSessionId()/getSessionFile()` (docs/extensions.md).
  Gate cleanup logic on `reason` so reloads don't double-fire.

## Prompt injection & hooks

- **Prompt injection via `before_agent_start`: mutate
  `event.systemPromptOptions.sections.<name>`** — pi diffs sections and
  patches only the changed ones (cache-friendly). Returning `systemPrompt` or
  setting `forceSystemPrompt` replaces the whole prompt for the run (a
  provider cache miss); prefer `sections` unless you truly need a forced
  prompt.
- **Pick the injection seam by cache behavior** (2026-12-15, top-of-mind design):
  `before_agent_start`'s returned `message` appends a custom message at the
  transcript TAIL (prefix-cache-safe, once per run) — the seam for standing
  reminders/guardrails. The `context` hook rewrites the message list, which
  makes Pi replay the prompt head — a per-call cache bust (radiance APC) and
  transcript bloat; reserve it for filtering/windowing, not injection.
  Per-turn re-injection is only worth its cost when freshness beats caching.
- **Inline nudge/prompt strings in index.ts are template literals** — an
  unescaped backtick in inserted text terminates the literal early (TS1005
  `',' expected` on a text line; observed 2026-12-14, self-review Q3 edit).
  Use plain text in nudge strings, and re-run tsc after editing them.

## Wiring & loading

- **Siblings travel with directory interpolation**: wire the extension as
  `"${./dir}/index.ts"` (interpolate the *directory*, not the file) so the
  store copy carries sibling data files (e.g. `soul.md`) beside `index.ts`;
  resolve them at runtime with `dirname(fileURLToPath(import.meta.url))` —
  verified under pi's jiti loader (`import.meta.url` and `__dirname` both
  resolve to the extension's real source path).
- **home.file `.source` on a runCommand `$out` links the *directory*.** A
  `runCommand` that `cp`s the file into `$out` yields a directory output;
  home-manager then symlinks that whole directory to the target path. pi's
  extension loader only picks up `extensions/*.ts` **files**, `*/index.ts`, or
  manifest subdirs — a directory sitting at
  `~/.pi/agent/extensions/ai-memory-pi.ts` is silently ignored: the extension
  never loads, its MCP tools never register, and the only trace is a "MCP tool
  discovery failed" line in the session log. Fix: point `.source` at the file
  inside `$out` (`"${ext}/ai-memory-pi.ts"`).
- **An in-repo extension that shells out to a CLI must authenticate itself**
  (the ai-memory reaper pattern): pi-web's process env carries no
  `AI_MEMORY_AUTH_TOKEN`, so an extension shelling out to the `ai-memory` CLI
  without exporting the root token eats a **silent 401** that looks exactly
  like "the extension never fired". Read the root token from
  `/run/agenix/ai_memory_env` and pass the exact `--session-id`. Debug a
  deployed-but-not-firing extension by diffing the repo eval
  (`.#nixosConfigurations.king.config.home-manager.users.zachary.`
  `programs.pi-coding-agent.settings.extensions`) against the deployed
  `settings.json` and inspecting the host process env
  (`tr '\0' '\n' < /proc/<pid>/environ`); **silent no-ops leave no server-side
  trace**, so log each decision point (reason, session file, entry count,
  token presence — never the token value) to /tmp and run in print mode.

## Verifying TS extensions

- **Typecheck gate**: `./pi-extensions-typecheck.nu` (repo root) runs
  `tsc --noEmit --strict` over every in-repo extension against the
  installed pi-coding-agent's own `.d.ts`, replicating the
  `extensions/default.nix` bundle layout (embedder extensions import
  `./embed.ts`, bundled beside `index.ts`). The nix build does not
  typecheck extensions, so run it before `./rebuild.nu` after editing
  any `pi/extensions/*`. The pi-monorepo root *is* the
  `@earendil-works/pi-coding-agent` package — symlink it (and
  `typebox`) into a scratch `node_modules/`; resolution is relative to
  the importing file, so typecheck a scratch copy, not the repo tree.
- **`node --check` fails on `.ts`** (`import type` syntax) — don't use it.
  Test behavior with a throwaway node harness that imports the extension file
  directly (node ≥24 strips types — but the scratch copy must keep the `.ts`
  extension; an `.mjs` copy is parsed as plain JS and dies on `import type`)
  and feeds it a mocked ExtensionAPI + synthetic branch events.
- **Harness gotchas**: ESM resolves imports relative to the *importing file*,
  so a harness in /tmp importing the repo extension fails on the extension's
  own deps (`typebox`) — copy the extension into the scratch dir and symlink
  its npm deps from pi's bundled tree
  (`/nix/store/…-pi-coding-agent-*/lib/node_modules/pi-monorepo/node_modules/`)
  into `<scratch>/node_modules/`.
- A live `pi -p -e <repo file>` smoke test **fails for extensions replacing an
  already-configured same-name tool**: the deployed store copy loads alongside
  and pi rejects the duplicate (`Tool "tool_search" conflicts with <repo
  path>`) — rebuild first, then probe headlessly. `pi -p --no-extensions -e
  <file>` does NOT surface a `model-only`/`defaultActive:false` tool (no MCP
  catalog → nothing promotes it) — the mock harness + post-rebuild `pi -p` run
  is the verification path for such tools.
- The nix build does **not** type-check in-repo extensions (no tsconfig
  anywhere under `pi/`) — a demo run is the real load test; for static
  checking use `nix shell nixpkgs#typescript --command tsc --noEmit
  --skipLibCheck --module esnext --moduleResolution bundler --target es2022
  --strict --types node <file>`.
- `registerTool` extensions: keep the `details` shape identical across
  **every** return — tsc infers `TDetails` from the first return and
  heterogeneous shapes fail TS2322 (observed on skill-search, 2026-12-14;
  tool-search avoids it by always returning both keys).
- A print-mode probe (`pi -p '…' -e <debug.ts>`) **also loads every extension
  configured in settings.json** — side-effectful ones fire against the probe
  session itself (observed: a probe run loaded the deployed unconditional
  reaper and prematurely finalized the still-live probe session); isolate with
  a scratch `PI_CODING_AGENT_DIR` when side effects matter. Path note: `pi` is
  a home-manager user package — absolute path
  `/etc/profiles/per-user/zachary/bin/pi`; `/run/current-system/sw/bin/`
  carries system packages only (`ai-memory` is there, `pi` is not).

## Probing an unverified extension-API seam

Scratch agent dir with `PI_CODING_AGENT_DIR=<dir>/agent`, symlink `auth.json`
from `~/.pi/agent/`, copy `models.json`/`models-store.json` (chmod u+w before
jq-editing), then drive it:
`pi --extension <probe.ts> -p '<exact task sequence>'`. For npm extensions
under test: `PI_CODING_AGENT_DIR=<dir> pi install npm:<pkg>` installs into the
scratch dir only (verified); md5 the live `settings.json` before/after as an
integrity guard; pre-declare in `extensions` any entry the extension would
auto-write on first start (pi-mcp-adapter adds `-builtin:mcp` otherwise — it
leaves an existing entry alone), keeping the nix-managed file authoritative.

## Pre-install screening of a candidate npm extension (zero install)

`npm pack <pkg>@<ver>` in /tmp downloads the tarball and runs NO scripts —
extract and read the README + `package.json` (`pi.extensions` entry,
`dependencies`, `scripts.postinstall`, `bin`) and grep the bundle for
config-write paths and native deps before deciding to install at all. If you
then boot the candidate's server bundle directly, isolate it with a fake HOME
(`HOME`/`XDG_CONFIG_HOME`/`XDG_DATA_HOME`/`CLAUDE_CONFIG_DIR` → scratch dir)
so its state files (session DBs, config caches) can't reach `~/.pi`/`~/.claude`;
the stdio `tools/list` recipe then yields the exact tool-schema overhead
(sum name+description+schema chars ÷ 4 ≈ tokens). Handshake version is
server-dependent — 2025-03-26 was silent on a FastMCP server, while
pi-context-mode accepted 2024-11-05; try both if one is quiet.

## Verifying bash-tool hooks (rewrite/compaction extensions)

The session jsonl records the command the model *issued* — an extension's
`tool_call` hook that mutates `event.input.command` runs *after* that record,
so the transcript shows the native command even when a rewritten form
executed. Detect rewriting from the **result format**, not the recorded
command (compare tool_result text against the native tool's known output).
And **probe bash-hook extensions single-process**: running N `pi -p` variants
in parallel starved rtk's version-check (1s/5s timeouts) → the
`guardWhenRtkMissing` runtime guard skipped all command handling →
`mode:"rewrite"` looked inert until a clean solo run showed it firing.
Parallel A/B probes can mask load-sensitive guards; confirm any "the extension
didn't fire" verdict with an isolated run.

## Related

- Tool exposure/tiering, deferred tools, ai-memory bridge description
  overrides: skill `pi-mcp`.
- Where these extensions are wired, the rebuild flow, and the eval smoke
  test: skill `pi-config`.