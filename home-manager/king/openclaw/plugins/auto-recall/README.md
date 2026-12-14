# auto-recall

Per-turn mem0-style memory preflight for the king OpenClaw gateway — the
counterpart of pi's auto-recall extension
(`home-manager/king/pi/extensions/auto-recall`).

On every substantive user prompt (≥3 terms), before the model call:

1. `memory_query` against the local ai-memory server (HTTP MCP JSON-RPC,
   bearer from `~/.local/share/ai-memory/auth-token`) with `answer:true` —
   the server LLM (radiance) synthesizes cited context over the top hits.
2. Relevance gate: a query term must appear in some hit's title/path, else
   nothing is injected. Insufficiency gate: when the synthesis says the
   snippets lack information, nothing is injected.
3. Fallback when the server has no synthesis provider or times out:
   durable-first hit snippets (`sessions/` pages demoted), top 3, ≤1500 chars.

The result is prepended to the turn as `<auto-recall>` context. Every
injection logs one `auto-recall: inject {"session":…,"memory":…}` JSON line
to the gateway log (`/tmp/openclaw/openclaw-gateway.log`) — tail it to see
exactly what the model receives. Bounded by
`PI_AR_MEMORY_TIMEOUT_MS` (default 8000 ms, under the 15 s hook budget); a
slow or dead server silently skips and never blocks the turn.

Deliberate deviations from the pi version:

- **No tool-activation half.** pi's semantic tool ranking + `setActiveTools()`
  is pi-specific; OpenClaw's Tool Search layer owns deferred-tool discovery,
  and `before_prompt_build`'s `toolsAllow` can only narrow the surface.
- **Non-interactive sessions never recall** (subagent/cron/heartbeat/
  incognito/acp, same gate as self-review).
- **Envelope handling.** Prefers the hook's `currentUserMessage` (the
  explicit current request); the `event.prompt` fallback strips the leading
  admission header and trailing platform envelope markers best-effort.

The corpus is per-project, not per-agent: pi and openclaw sessions both
write `zbellpeppers-nix-config`, so recall includes pi's captured assistant
answers even though openclaw's own stop observations carry no reply text
(upstream assistant capture does not cover openclaw yet).

Env knobs (same names as pi's extension): `PI_AR_MEMORY_URL`,
`PI_AR_TOKEN_FILE`, `PI_AR_TOP_K`, `PI_AR_MEMORY_TIMEOUT_MS`.
