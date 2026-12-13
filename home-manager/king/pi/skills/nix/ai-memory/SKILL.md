---
name: ai-memory
description: "Use when configuring or operating the ai-memory long-term memory server on king (hosts/king/ai/ai-memory.nix): its LLM settings (consolidation, the 'dream'/sleep-time pass), enabling background jobs, reading its rendered config, or forcing a memory job to run, including swapping the embedding model. Trigger signals: 'ai-memory embedding', 'swap embedding model', 'embedding dim mismatch', 'expected dim X got Y', 'ai-memory config', 'ai-memory sleep settings', 'dream pass', 'dream run', 'memory consolidation', 'memory not consolidating', 'force ai-memory to run', 'ai-memory config.toml', 'unknown LLM task', 'close open sessions', 'open sessions', 'finalize-session', 'stale session', 'session not closing', 'No open ... sessions matched', 'assistant capture', 'capture_assistant', 'stop observation empty', 'session page stub', 'M3 no-LLM heuristic', 'consolidate_on_session_end', 'auto-recall irrelevant', 'purge-session', 'never ended notice', 'idle auto-end', 'idle_end_after_hours', 'cold session auto-finalize'."
---

# ai-memory

The long-term memory server for pi (and any agent on this box): one Rust
binary as a hardened systemd service, tracking upstream `main` via the
`github:akitaonrails/ai-memory/main` flake input (refresh with
`nix flake lock --update-input ai-memory`). NixOS module:
`hosts/king/ai/ai-memory.nix` (there is no top-level `ai/` directory).
pi reaches it through the generated `ai-memory-pi` extension (live at
`~/.pi/agent/extensions/ai-memory-pi.ts`, a store symlink), built at build
time by running the flake input's `install-hooks --agent pi --apply`
(`king/pi/ai-memory/default.nix`) — ai-memory bumps regenerate it automatically;
there is no committed copy to re-vendor. The generated pi
`.source` must point at the **file inside `$out`**, not the runCommand
output directory — a directory symlink at the extensions path is silently
ignored by pi's loader (no `memory_*` tools register; skill `pi-config`).

## Config surface

- `services.ai-memory.settings` is **freeform TOML passthrough**: typed
  options exist for common non-secret keys, but untyped keys (e.g. `dream`,
  `llm.dream`) pass straight through to the rendered `config.toml`. A typo'd
  key raises no option error — verify names against upstream source before
  writing them (see below).
- The rendered config is a store file passed via `--config` on ExecStart:
  find it with `systemctl cat ai-memory` (or eval the ExecStart attr — skill
  `nix-agent`) and `cat` it. It is not an editable file under
  `/var/lib/ai-memory`.
- Global LLM keys already point at radiance vLLM: `llm_provider =
"openai-compat"`, `llm_model = "qwen"`, `llm_base_url =
"http://127.0.0.1:8000/v1"`, `llm_api_key_file =
"/run/agenix/radiance_api_key"`, plus `llm_compat_disable_thinking = true`.
- Per-task overrides live in `[llm.<task>]` tables (`provider`, `model`,
  `base_url`, `api_key_env`, extra headers). Valid task names are
  enumerated in upstream `LlmTask::from_config_key` (consolidation, rerank,
  auto_improve, bootstrap, lint, dream, …); an unknown name fails at load
  with `unknown LLM task llm.<name>`.

## Embeddings & swapping the embedding model

Embeddings are served by radiance's openai-compat `/v1/embeddings` (verified
from `hosts/king/ai/ai-memory.nix`, Dec 2026: base_url `http://127.0.0.1:8000/v1`,
model `gemma2-embed`, dim 768, gemma task prefixes — query
`task: search result | query: `, document `title: none | text: `) — the llama.cpp
CPU sidecar (port 9931, GGUFs) that served them until then is gone; the
throughput baselines below were measured on that sidecar, so re-benchmark any
endpoint you actually serve from.

- **Swapping the model is a first-class operation — no DB rebuild.** Every
  embedding row in `page_embeddings` carries its `(provider, model, dim)`
  triple (denormalised, migration V61), so changing
  `embedding_model`/`embedding_dim`/`embedding_base_url` in
  `hosts/king/ai/ai-memory.nix` + the sidecar model flag in
  `hosts/king/ai/default.nix`, rebuilding, and backfilling is the whole
  migration. Backfill via the `ai-memory embed` CLI or `POST /admin/embed`
  (supports `reembed`/`dry_run`, and purges stale rows whose triple no
  longer matches) — source: `crates/ai-memory-consolidate/src/embed.rs`,
  shared by CLI + endpoint + scheduler.
- **The openai-compat embedder hard-checks the returned vector length
  against `embedding_dim`** (fails with "expected dim X, got Y") and does
  **not** send OpenAI's `dimensions` truncation param; llama.cpp 1.1.0 has
  no MRL-truncation flag either. The model's native dim must equal
  `embedding_dim` (e.g. Qwen3-Embedding-8B Q8_0 → 4096).
- **Qwen3-Embedding is instruction-aware**: set
  `embedding_query_prefix` (e.g. the card's `Instruct: …\nQuery:` text) and
  leave `embedding_document_prefix` unset (doc side takes no prefix). Keys
  are raw prepended strings; real newlines render fine — the module uses
  `pkgs.formats.toml`, which emits a multiline `"""…"""` string.
- **Model availability**: Qwen publishes official GGUFs for the whole
  Qwen3-Embedding family (0.6B/4B/8B repos on HF), so GGUF isn't the
  blocker it appears. For embedders with no GGUF, the expected path is a
  safetensors-native server (vLLM `--task embed`, HF TEI, Infinity) —
  GGUF is only a llama.cpp/ollama thing.
- **Published radiance embedding containers** (Dec 2026): exactly one —
  `StillDeadcode/embeddinggemma2-bf16` (1.4 GiB BF16 `.rad`, native **768**-dim,
  8K context, text/image/video/audio). No Qwen3-Embedding container exists:
  serve the HF checkpoint directly or `rad-convert` with
  `data/recipes/qwen3-retrieval-ffn-iq8r-rtn.recipe` (FFN IQ8R, RTN, marked
  experimental).
- **MRL truncation is unreachable through openai-compat** (no `dimensions`
  param sent, hard dim check): gemma2's 768/512/256/128 ladder is unusable —
  `embedding_dim` must equal the native dim. gemma2 task prefixes (model card,
  asymmetric search): query `task: search result | query: `, document
  `title: none | text: ` — both fit `embedding_query_prefix` /
  `embedding_document_prefix` (static strings; no per-page title formatting on
  the doc side).
- **`ai-memory embed` CLI mechanics** (locked source `commands/embed.rs`):
  `--dry-run` counts without writing; `--force` maps to server `reembed=true`
  and WITHOUT `--project` fans out across every project in the workspace — the
  migration-safe form; stale rows are purged by their `(provider, model, dim)`
  triple; the exit code reflects failed pages (re-run to retry). `/admin/embed`
  is root-only — if the CLI's credential path 401s (seen on `handoffs`/`call`
  AND `embed`), POST it with the root bearer.
- **Verifying a completed migration**: `serve` runs a **startup embedding
  backfill** — the journal prints `startup embedding backfill completed
  scopes=N embedded=N failed=N elapsed_ms=N` (plus a startup INFO naming the
  stale stored triples when they differ from configured); a fast backfill is
  normal, not a fake success (111 pages ≈ 1 s on GPU). Purity check: root-
  bearer `POST /admin/embed` with `{"dry_run":true,"all_projects":true,
  "workspace":"default","project":"","reembed":false}` → `would_embed: 0`
  means every page carries the configured triple.
- **pi consumers hardcode the embed model name** (tool-search
  `PI_TS_EMBED_MODEL ?? …`, auto-recall `PI_AR_EMBED_MODEL ?? …`; defaults
  repointed to `gemma2-embed` in 0b7f637b; no env override set anywhere in
  the repo): renaming the fleet
  entry auto-invalidates their disk caches (cache key = sha256(model + text));
  keeping the old name while swapping the model silently reuses stale-dim
  vectors. Repoint both defaults, rebuild, restart pi sessions.
- **Benchmarking a candidate before swapping**: download the GGUF to
  `/tmp/agents` (real disk on this box, not tmpfs), run a scratch
  `llama-server` on a spare port (9932), probe `/v1/embeddings` with a
  short + page-sized input, then `bg_kill` the scratch server between
  candidates so benchmarks aren't contended. Measured baselines (7950X,
  CPU-only, Dec 2026): 0.6B Q8_0 ~520 tok/s / 2560-dim 4B ~139 / 8B Q8_0
  ~85 tok/s.
- **Readiness-wait pitfall**: llama-server answers `503
{"Loading model"}` while loading — and `curl` exits 0 on any HTTP
  response, so a `curl … && ready` loop accepts the 503 and the next call
  fails. Gate on the status code: `curl -s -o /dev/null -w '%{http_code}'`
  must equal 200 before probing.
- **Before swapping an endpoint's model, verify who actually consumes it**
  (grep the consumers' real configs, not repo comments — a stale comment in
  `ai-memory.nix` once claimed Zed shared the endpoint; Zed's settings had
  no reference to it).

## "Sleep settings" = the dream pass

- The idle/sleep-time LLM job is the **dream pass** (upstream design docs
  §B2–B4): rewrites/merges cold page clusters with the LLM. OFF by default;
  it starts only when `[dream] enabled = true` AND a provider AND an
  embedder are configured.
- **No manual trigger exists** — no CLI subcommand, no MCP tool, no HTTP
  endpoint. `run_dream_pass` is only called from the in-process scheduler
  loop started under `serve`. (Other maintenance jobs DO have CLI
  subcommands, e.g. `forget_sweep` — dream does not.)
- The scheduler runs only when both gates pass: the box has been quiet for
  `idle_window_secs` (default 300 s; a shared client-activity clock bumped by
  MCP calls measures it, and returning activity cancels an in-flight run)
  AND the project has ≥ `min_cold_pages` (default 2) cold pages.
- `DreamSettings` fields (all `0`/unset ⇒ conservative defaults):
  `enabled`, `interval_secs` (consideration cadence), `idle_window_secs`,
  `min_pts`, `max_eps`, `max_clusters_per_run` (default 8),
  `min_cold_pages` (default 2).
- To force a first run: temporarily lower `idle_window_secs` (and
  `min_cold_pages` if needed) in `hosts/king/ai/ai-memory.nix`, rebuild +
  restart `ai-memory`, wait one quiet window, then revert. There is no
  one-shot command.
- **First tick fires ~`interval_secs` (default 1 h) after service start** —
  the scheduler loop sleeps the interval _before_ its first idle check, so a
  10-minute post-rebuild check always shows nothing; that's normal, not a
  failure. Watch with
  `journalctl -u ai-memory -f -o cat | grep -i dream` and look for
  `dream pass tick completed` — `merged=0, superseded=0` is also a success
  signal (pass ran, nothing cold enough to merge).
- Any memory tool call from any agent session (pi) bumps the
  shared activity clock and skips/cancels the tick.
- To check whether the dream config is live at all, grep the **running**
  rendered config (store path from `systemctl cat ai-memory`) for the key —
  committed-but-not-activated config shows 0 matches there even after the
  nix commit (a switch applies it — skill `nix-agent`).
- Dream can only merge pages that already exist — when session pages are
  metadata stubs (M3 heuristic footer), the gap is upstream: assistant
  capture / session-end consolidation (next section).

## Assistant answer capture & session-end consolidation

**Symptom**: a question asked across several sessions comes back from
memory/auto-recall as thin metadata stubs — retrieval ranks fine but the
corpus never contained the answers. Diagnose before touching retrieval:

1. `memory_read_session_observations` (deferred since 2026-12-12 — load via
   `tool_search` if not declared) with `kinds:["stop"]` on a session that
   asked it: empty `body` = the assistant's answer was never captured
   (the bridge records `user-prompt` and truncated `post-tool-use` bodies
   either way).
2. Session page ending `_Synthesised by ai-memory (M3, no-LLM heuristic)._`
   with `consolidation: null` = no LLM pass ever upgraded the page.

Both gaps default OFF; assistant capture is a **double opt-in** — enable
both halves:

- **Server**: `capture_assistant = true` in `services.ai-memory.settings`
  (upstream `docs/config-properties.md`: server-side half of the assistant
  turn capture opt-in on native Stop events, Pi included). Stores the final
  turn only, capped by `assistant_excerpt_max_bytes` (default 2000 bytes,
  hard-clamped 16 KiB), sanitized client- and server-side before store.
- **Client**: `--capture-assistant` on the `install-hooks` run in
  `home-manager/king/pi/ai-memory/default.nix` — the generated `ai-memory-pi` bridge
  carries the hook; without the flag it sends nothing.

Session pages additionally need `consolidate_on_session_end = true` (same
settings block, default `false`) — that queues the LLM consolidation that
replaces the M3 stub at SessionEnd. Correct pipeline: capture answers →
consolidate at session end → dream compacts/merges later (dream is
downstream — it can't invent answers that were never captured).

## Exposing to the LAN with auth (root bearer)

Procedure proven for LAN exposure (wife's agent on the LAN, Dec 2026):

- **The module asserts** `isLoopback || secretsFile != null` — any non-loopback
  `bind` _requires_ `ageSecret`/`sopsSecret`/`environmentFile`; eval fails
  without it. It also asserts no secret keys inside `settings.auth`.
- **Two ragenix secrets carry one token value, different formats**: an
  env-format file `AI_MEMORY_AUTH_TOKEN=<token>` for the service's
  `EnvironmentFile` (agenix owner `root` mode `0400` — systemd parses
  EnvironmentFile as root before setuid), and a **raw** `<token>` file for the
  pi extension (owner `zachary` `0400`). The extension trims whole-file
  content as the bearer — it does not parse `KEY=value`.
- **pi extension token resolution** (per request): embedded TOKEN →
  `AI_MEMORY_AUTH_TOKEN` env → `<XDG_DATA_HOME|~/.local/share>/ai-memory/auth-token`.
  Hand it the token declaratively with a home-manager out-of-store symlink:
  `home.file.".local/share/ai-memory/auth-token".source =
config.lib.file.mkOutOfStoreSymlink "/run/agenix/<secret>";`. A plain
  `.source` on a runtime path tries to copy it into the nix store (secret
  leak + build failure since the target doesn't exist at build time);
  `mkOutOfStoreSymlink` lives under HM's lib (`config.lib`), not nixpkgs `lib`
  — the module function needs `config` in its args.
- **Lockout risk**: enabling a root bearer without giving the pi extension
  the same token makes every pi request 401. Ship both in one change; the
  gap window is seconds and self-healing (pi re-resolves per request; hook
  captures spool offline). home-manager here is a **NixOS module** (single
  `./rebuild.nu` activates system + HM together — no separate step).
- **Firewall**: NixOS firewall drops inbound by default — `bind = "0.0.0.0"`
  alone exposes nothing. The module's `openFirewall` opens the port to
  _everyone_; for subnet scoping add a
  `networking.firewall.extraInputRules` rule (one string, `\n`-separated
  rules, pattern proven in `hosts/king/network/default.nix`).
- **Memory isolation for a second agent/human**: scope is workspace/project
  auto-derived from cwd — a distinct repo/project never mixes memories on a
  shared server. Add per-user `aim_` credentials (audit attribution) and
  per-project `restricted` flags for stronger isolation (upstream
  `docs/users.md`); the default deployment is tokenless-anonymous, so never
  expose it without auth.

## Closing open sessions (idle auto-end; `finalize-session`)

**Automatic counterpart — server-side idle auto-end** (verified against the
locked upstream source, Dec 2026): `[sessions] idle_end_after_hours` in
`services.ai-memory.settings` (declared in `hosts/king/ai/ai-memory.nix`;
`0` or maintenance-off disables it) makes the `serve` maintenance scheduler
run `run_idle_end_tick` every **15 min** (`IDLE_END_INTERVAL_SECS`,
stateless + idempotent — no persisted cadence). It ends open sessions whose
last activity is older than the cutoff with the full effects of a real
SessionEnd (summary page, consolidation job, watermark) — but it **never
creates a handoff** (that stays the hook path's decision). Mechanics:

- Batch cap **25/tick** (`IDLE_END_BATCH`); the selection over-fetches past
  active-run exclusions so a backlog of excluded sessions can't starve it.
- Sessions bound to an active managed run are excluded (their lifecycle
  belongs to the run).
- A real `SessionEnd` landing mid-tick wins at every seam (summary page is a
  conditional write keyed on the version seen at selection; the end stamp
  re-verifies open-state + observation count in a CAS) — the tick never
  steals a session a live hook owns.
- Distinct from the dream pass (compacts cold _pages_) and from the manual
  CLI below. Source: `crates/ai-memory-hooks/src/idle_end.rs`,
  `crates/ai-memory-cli/src/commands/serve.rs`.

Manual path — stale/never-ended sessions (crashed terminals, agents without
SessionEnd hooks) are closed with `ai-memory finalize-session` — it lists the scope's open
sessions and posts a synthetic `session-end` per match (normal SessionEnd
consolidation runs, `ended_at` stamped). Run it from the repo dir so
`.ai-memory.toml` picks the right scope.

```sh
ai-memory finalize-session --agent pi --all --all-owners   # from ~/nix-config
```

- **`--agent` defaults to `codex`** (backward compat) — omitting it prints
  `No open codex sessions matched …` and finalizes nothing for pi/hermes/
  openclaw sessions. One agent kind per run; loop over agents to drain all.
- **Owner filter**: by default only your own + unattributed sessions are
  visible (protects teammates'/other actors' live sessions). Pass
  `--all-owners` to include sessions captured under other actor identities —
  but that closes _every_ open session of that agent in the scope, including
  genuinely-live ones; prefer `--session-id <uuid>` targeting when unsure.
- **Root-token auth + owner filter don't mix**: authenticating with the root
  token makes the caller the root actor, so the default owner filter matches
  nobody — root token without `--all-owners` prints `No open pi sessions
matched` even with open sessions present (observed Dec 2026: same call,
  same scope, flipped only by the flag). The safe admin-cleanup combo is
  root token + `--all-owners` + exact `--session-id` — the pin keeps the
  flag from widening the target set. There is no per-owner selector flag.
- `--reopen --session-id <id>` re-finalizes an already-ended session (picks
  up late observations).
- Inspect before closing via the HTTP API (port from `systemctl cat
ai-memory`). The admin endpoints are **root-only in multi-user mode** — the
  pi extension's `aim_` user token gets 403 `admin operation is root-only`
  (no token at all → 401 `auth required`); use the root token from
  `/run/agenix/ai_memory_env` (`AI_MEMORY_AUTH_TOKEN=`, don't print it). Query params are all required:
  `workspace`, `project`, `agent` — and the endpoint **caps at 1 result
  unless `all=true`** (a capped probe looks like "no sessions"):

  ```sh
  t=$(sed -n 's/^AI_MEMORY_AUTH_TOKEN=//p' /run/agenix/ai_memory_env)
  curl -s -H "Authorization: Bearer $t" \
    'http://127.0.0.1:<port>/admin/open-sessions?workspace=default&project=<proj>&agent=pi&all=true&all_owners=true' \
    | jq -r '.sessions[].session_id'
  ```

- **Count discrepancies are expected, not drift**: the webui/registry
  `open_session_count` counts every actor's open sessions, while a plain
  per-agent query shows only your own (and never more than 1 without
  `all=true`). Sum `all=true&all_owners=true` per agent to reconcile.
- **No endpoint enumerates CLOSED sessions** (`/api/v1/sessions`,
  `/admin/sessions` → 404; `open-sessions` covers open only). For a
  server-wide ground-truth census — e.g. "did any agent-X sessions survive
  the purge?" — use the root bearer: `POST /admin/backup` returns a gzip
  tarball of `wiki/` + `db/memory.sqlite` (verified Dec 2026). Copy the
  sqlite out and open it read-only (`file:…?mode=ro`) — the live DB is
  `ai-memory`-user-owned, unreadable from your own shell. `sessions` carries
  `agent_kind`, `cwd`, `summary_page_id` (null = pageless/orphan row);
  `purged_sessions` is the purge ledger. Restricted projects (e.g.
  `sarah-hermes`) need the root bearer even for reads — an `aim_` key fails
  with an explicit "not authorized … access problem, not empty memory".
  Delete the snapshot afterwards — it carries every project's pages.
- An agent accumulating many never-ending sessions (e.g. openclaw) usually
  means its hooks aren't installed or its gateway died without FIN — worth a
  separate look if the number keeps growing.
- **"Never ended" compass/briefing notices are heuristics — verify before
  debugging**: they fire whenever transcript activity is newer than the last
  server-side session-end. Observed false-alarm chain (Dec 2026): a session
  ran `finalize-session --session-id <own-id>` as a live test, then kept
  running 12 more minutes — the server marked it ended while its transcript
  kept growing, so the next session's briefing claimed it "never ended".
  Verify: open-sessions probe (`all=true&all_owners=true`) → journal
  `session ended … session=<id>` lines → transcript mtime vs end timestamp.
  **Don't test finalize against your own live session** — it marks a running
  session ended; cosmetic only (the natural SessionEnd at real end
  re-summarizes the whole transcript; `--reopen` re-stamps meanwhile).

## Bumping the flake input (tracking main)

- Flow: `nix flake lock --update-input ai-memory` → eval smoke → build the new
  package → verify our rendered config parses under the new binary (migrations
  - scheduler init, no unknown-key errors) → dry-activate. Schema drift fails
    loudly at startup (unknown keys refuse boot) — that's the guard, but land
    bumps with a rebuild test, not just a lock update.
- **Config-compat test pitfall**: `nix eval` prints the config TOML store path
  without realizing it — running the new binary against an unrealized path
  silently exercises _defaults_, not our config. Realize it first
  (`nix build --no-link --print-out-paths <config-drv>` or via the build) and
  point `--config` at the real file.
- Before repointing across a big drift, schema-check our keys against the new
  rev's `config.rs` (procedure below) — don't discover a renamed key at boot.
- **Pre-screen the rev range before building** (free, no eval): GitHub's
  compare API between locked rev and new tag
  (`/repos/akitaonrails/ai-memory/compare/<old>...<new>`) gives commit
  messages + changed-file list. `config.rs` untouched ⇒ our rendered
  config is schema-safe; hooks/`install-hooks`/`render_shared` diffs tell
  whether pi-bridge drift is expected.
- **Pi-bridge drift diff** (verified on v3.7.5, bridge byte-identical):
  evaling the merged HM attr
  `home-manager.users.zachary.home.file.".pi/agent/extensions/ai-memory-pi.ts".source`
  returns a _string with store-path context_ — `.drvPath`/`.source`
  access throws "expected a set but found a string with context". Recover
  the drv via `builtins.getContext` (the error text also prints the
  planned output path), then realize and diff:
  `nix eval --raw --impure --expr '... builtins.head (builtins.split " " (builtins.getContext <attr>))'`
  → `nix-store --realise <drv>` →
  `diff ~/.pi/agent/extensions/ai-memory-pi.ts <new-output>/ai-memory-pi.ts`.
  Identical ⇒ no pi-side action; a diff ⇒ review before switching.

## Reading upstream source (at the locked rev)

Verify schemas against the locked source instead of guessing:

```
cd $(nix eval --raw --impure --expr '(builtins.getFlake "/home/zachary/nix-config").inputs.ai-memory.packages.x86_64-linux.default.src')
```

Key files: `crates/ai-memory-cli/src/config.rs` (schema),
`crates/ai-memory-consolidate/src/dream.rs` (dream behavior/defaults),
`crates/ai-memory-cli/src/commands/serve.rs` (scheduler),
`docs/config-properties.md` (key defaults table — `capture_assistant`,
`consolidate_on_session_end`, …),
`crates/ai-memory-hooks/src/assistant_capture.rs` (Stop-event capture hook),
`crates/ai-memory-hooks/src/idle_end.rs` (idle auto-end tick),
`nix/settings-options.nix` (typed NixOS options). Same procedure as skill
`nix-config` "Inspecting a pinned flake input's source".

## Writing pages from any agent (tool quirks)

- **A `memory_write_page` client-side timeout does not mean failure** — the
  write often lands anyway (observed Dec 2026: the call timed out, but
  `procedures/git-signing-hang.md` was written and searchable). Verify with
  `memory_query` for the page title/path before retrying; a blind retry
  creates duplicate pages.
- **Pinned pages inject into every session start** — same permanent context
  cost as a skill description. When moving a skill into memory to shed
  per-session weight, keep the page unpinned; make it discoverable by
  putting the literal error strings in the body instead.
- **Bulk page deletion from codemode: probe the result shape first.**
  `memory_recent` may return a JSON _string_ rather than an array (Dec
  2026: a delete loop read `h.path` off an unparsed string → `undefined`
  → every `memory_delete_page` call arrived as `{}` and failed
  `path: missing`). Normalize (`typeof r === "string" ? JSON.parse(r) : r`)
  and run a bounded test delete of a few pages before the full sweep.
- **Page deletion ≠ session purge.** `memory_delete_page` removes the wiki
  page (search/recall go blind to it) but leaves the underlying session
  rows/observations in the DB — status counts still show them. True purge
  is `ai-memory purge-session --session-id <uuid>` (previews counts without
  `--confirm`; dry run is rolled back), which is **root-bearer-only** in
  multi-user mode — an `aim_` API key gets 401 on `/admin/purge-session`.
  Recovery: `memory_restore_page` (admin-only). No pre-sweep snapshot
  needed: `memory_delete_page` checkpoints the wiki git tree itself on
  every call (response carries `pre_checkpoint`/`checkpoint` hashes) and
  removes the page's superseded versions too (observed Dec 2026: 59-page
  stub sweep took pages_all 108→31 alongside pages_latest 84→25).
- **When the `memory_*` tools are not registered, drive the server over
  raw MCP** — the pi bridge discovers tools once at session start; if the
  server was down then (fresh install/restore window), they never register
  and semantic search finds nothing. Workaround (verified Dec 2026):
  POST JSON-RPC to `http://127.0.0.1:<port>/mcp?flavor=moonshot` with
  `Authorization: Bearer $(cat ~/.local/share/ai-memory/auth-token)` —
  `tools/list`/`tools/call` work without an initialize handshake. Send
  `Accept: application/json, text/event-stream` too — a narrower Accept gets
  406 "Not Acceptable" (verified Dec 2026). Port
  from `systemctl cat ai-memory`. The `aim_` token covers every MCP tool
  including `memory_delete_page`; all `/admin/*` HTTP endpoints stay
  root-only (403). `/reload` re-registers the bridge tools.
- **`memory_patch_page` is section-level only** (ops: `append`,
  `add_section`, `replace_section` + `section_sha256`) — there is no inline
  text replacement. Surgical line edits ⇒ full-page `memory_write_page`
  rewrite: `memory_read_page` returns the whole `frontmatter` (kind/tier/
  tags) — pass those back plus `expected_page_id`, because write "clears
  omitted metadata" (verified Dec 2026: an 8-page rewrite sweep preserved
  tags/tier/kind this way).
- **Handoff maintenance + token-bearing raw calls**: `memory_handoff_cancel`
  / `memory_handoff_list` exist server-side but are NOT bridged into pi's
  toolset, and the `ai-memory handoffs` / `call` CLIs 401 (their credential
  path ≠ the aim_ token) — drive both via raw-MCP `tools/call` (verified Dec
  2026). Inline `$(cat …/auth-token)` in a bash tool command can be mangled
  by secret redaction (`$(cat` → `***`), yielding a shell syntax error — put
  token-bearing curl in a small `/tmp/agents` script and invoke the script.
- **Query-hit triage**: `<mark>` tags in a `memory_query` snippet mark real
  FTS matches; unmarked low-rank hits are vector/graph fusion noise (a
  two-term OR sweep returned ~50 unmarked non-matches alongside the real
  ones). For reference scrubs trust only marked hits. The wiki tree itself
  is not greppable from the user account (server data-dir `/var/lib/ai-memory`
  is root-owned; the CLI's `~/.local/share/ai-memory` default is a different
  tree) — verify page contents through `memory_read_page`/`memory_query`,
  not on-disk rg.
- **Bulk M3 stub sweep, classification**: stub snippets start with
  "N prompts…" or backticked tool counts (`` `non-file`: … ``);
  consolidated pages carry prose. Read keeper bodies in full before
  sweeping and confirm the M3 footer
  (`_Synthesised by ai-memory (M3, no-LLM heuristic)._`) on delete
  targets; verify after with `memory_status` counts + `memory_recent`.
- **Prefer decay maintenance over hand-purging stubs**: session stubs are
  episodic-tier with natural decay/eviction; `decay.compact_cold_episodic`
  (compact cold stubs to abstract+keep-tokens) and
  `decay.dedup_cold_clusters` (collapse near-duplicate cold clusters) are
  both enabled on king. Reserve manual deletion for durable pages of
  retired projects. Caveat (verified Dec 2026, v3.7.4): decay never reaches
  the RAW OBSERVATIONS of stub sessions whose page was deleted —
  forget-sweep's observation-prune pass deletes observations only for
  sessions with a still-live summary page, and is off by upstream default
  (`decay.observation_retention_days = 0`; king sets 30 since 2026-12-12,
  applied by the daily scheduled sweep, `forget_sweep_interval_secs`
  default 86400). Deleting stub pages orphans
  their observations from every decay path; the only removal route is
  `purge-session` (root bearer). The sweep itself never orphans: its
  prune pass runs LAST, and captures whose page was evicted in the same
  run are kept as the only surviving copy (sweep.rs design note) — the
  orphan trap is specific to manual page deletion. Also (verified in
  router.rs): the M3 heuristic session page is ALWAYS written at
  SessionEnd — no skip flag exists; `consolidate_on_session_end`
  (king: on) upgrades it to an LLM summary afterwards, so future stubs
  are transient by pipeline design. Per-session counts are cheap to measure:
  `memory_read_session_observations` with `limit:1` →
  `.session.observation_count`; a `-32602 not found` means the session row
  lives in a different project scope (e.g. a hermes cwd-fallback junk
  project), not that the data is lost.

## Verification

1. `nix eval --json --impure --expr 'let f = builtins.getFlake "/home/zachary/nix-config"; in f.nixosConfigurations.king.config.services.ai-memory.settings'` — one bundled expr; `nix eval` takes only one positional attr. Use `--json` for non-string attrs — `--raw` on an int fails with `cannot coerce an integer to a string` (observed Dec 2026 reading `settings.sessions.idle_end_after_hours`; the error still confirms the value).
2. Verification (skill `nix-agent`): nix-agent MCP flow (check → build
   → diff → switch); eval smoke + shell `nvd diff` remain the rootless
   fallbacks; `./rebuild.nu` stays the human entrypoint.
3. `cat` the new `…-ai-memory-config.toml` store path from the service's
   ExecStart to confirm the rendered keys.
4. Live service check: `systemctl is-active ai-memory`; the MCP/HTTP server
   attaches at session start, so a running pi session needs a
   restart to see server-side changes.
