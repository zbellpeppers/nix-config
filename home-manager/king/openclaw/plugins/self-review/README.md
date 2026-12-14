# self-review

Watermark-gated session self-review for the king OpenClaw gateway — the
counterpart of pi's self-review extension
(`home-manager/king/pi/extensions/self-review/index.ts`).

## How it works

1. `before_prompt_build` / `after_tool_call` accumulate per-session counters
   (user messages, corrections matching a regex, tool errors).
2. `agent_end` gates on: ≥15 assistant turns since the last fire (first fire
   needs ≥8 turns and ≥2 user messages) AND a learning signal in the window
   (a correction, or ≥3 tool errors). Subagent/cron/heartbeat/incognito/ACP
   sessions never fire.
3. On fire, the finished turn is forked via
   `api.runtime.subagent.runForkedTurn` with `read`/`ls`/`exec` — a hidden
   reviewer run on the session's own model and cached prefix, fire-and-forget
   (forks of this plugin serialize one at a time, 10-minute budget).
4. The reviewer first self-gates (bounded assessment over the inherited
   context — pi's gate-the-spawn adapted to the fork model): nothing durable
   → stop; structural drift only → fix `INDEX.md` inline; otherwise it
   extracts durable lessons only (no negative claims, no environment-
   dependent failures, no one-off narratives) and edits skills in
   `home-manager/king/openclaw/skills/` plus `INDEX.md`. It runs
   `git add -N` for new files and never commits, pushes, rebuilds, or sudoes.
   Activation is a human `./rebuild.nu`.

Watermarks persist to `~/.openclaw/self-review-watermarks.json` (runtime
state; a gateway restart re-counts the live window but keeps cadence).

Observability, all in the gateway log (`/tmp/openclaw/openclaw-gateway.log`):
every time the hard turn interval is met, one `[self-review] gate {…}` line
records the window counters and the decision (`fire`, `skip:first-fire`,
`skip:signals`); a fire additionally logs `review settled`, `fork refused`,
or `fork failed`. Silence means the interval wasn't met. The reviewer's own
output is the uncommitted repo diff it leaves (skills + `INDEX.md`).
Tuning constants live at the top of `index.ts` — edit, commit, rebuild.

## Config

Requires `plugins.entries.self-review.hooks.allowConversationAccess = true`
(non-bundled plugin forking conversations). No other knobs; the manifest
config schema is intentionally empty.
