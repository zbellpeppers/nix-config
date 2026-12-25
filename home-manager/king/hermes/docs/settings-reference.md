# Hermes Agent — Settings Reference (v1.0.8)

Generated from the hermes-agent source at tag `v1.0.8` (commit `a6a705983d77be85fa50121eb5f7768f4f6c321d`). Authoritative sources: `hermes_cli/config_defaults.py` (`DEFAULT_CONFIG` + `OPTIONAL_ENV_VARS`), `hermes_cli/config_schema.py` (section defaults), `hermes_cli/config_providers.py` (provider shape), `hermes_cli/config.py` (write guards / validation). Regenerate by re-running the extraction against a new tag — do not hand-edit defaults.

## How this maps to Nix (king)

`services.hermes-agent.settings` renders as `~/.hermes/config.yaml` and is deep-merged into the file on disk at activation — declared keys win, undeclared keys are preserved. Secrets go in `~/.hermes/.env`, merged from `environmentFiles` (agenix paths); never put secrets in `settings` or `environment` (Nix store is world-readable). `mcpServers` in the Nix module is merged into `settings.mcp_servers`. `configFile` bypasses `settings` entirely (copied as-is each activation).

**Managed mode:** while `services.hermes-agent.enable = true`, activation writes `~/.hermes/.managed` and the desktop launcher sets `HERMES_MANAGED` — every config write (desktop settings panes, `hermes config set/edit`) is refused. Ad-hoc editing requires `services.hermes-agent.enable = false` plus a one-off `rm ~/.hermes/.managed`. Re-enabling re-asserts managed mode and deep-merges your manual config.

**Precedence (highest first):** CLI arguments → `~/.hermes/config.yaml` → `~/.hermes/.env` → built-in defaults in this guide. `hermes config set UPPER_SNAKE …` writes to `.env`; dotted keys write to `config.yaml`.

## Providers and the default model

`model` selects the default: either a string (`"anthropic/claude-sonnet-4"`) or a mapping with `default` + `provider` (canonicalized by `hermes_cli/config.py`). `providers` is a dict keyed by provider id; entries are normalized by `hermes_cli/config_providers.py`. Recognized fields: `base_url` (aliases `url`, `api`), `api_key`, `key_env` (alias `api_key_env`), `key_cmd`, `api_mode` (alias `transport`; `openai` → `chat_completions`, `anthropic` → `anthropic_messages`, `responses` → `codex_responses`), `model` (alias `default_model`), `models`, `context_length` (int > 0), `enabled` (default true), `rate_limit_delay`, `discover_models`, `extra_body`, `extra_headers`, `ssl_verify`, `ssl_ca_cert`, `catalog_provider`. An entry is dropped unless it has both a name and a usable URL. Legacy `custom_providers` (a list) is still read, but `providers:` is the modern form.

```yaml
model:
  default: muse
  provider: radiance
providers:
  radiance:
    base_url: "http://127.0.0.1:8000/v1"
    api_mode: chat_completions
    key_env: RADIANCE_API_KEY
    model: muse
    context_length: 327680
```

Nix equivalent for king (key from the existing agenix env file — do not inline the value):

```nix
services.hermes-agent = {
  enable = true;
  package = hermesPackage;
  environmentFiles = [ "/run/agenix/radiance_api_env" ]; # literal runtime path: config.age is NixOS-level
  settings = {
    model = { default = "muse"; provider = "radiance"; };
    providers.radiance = {
      base_url = "http://127.0.0.1:8000/v1";
      api_mode = "chat_completions";
      key_env = "RADIANCE_API_KEY";
      model = "muse";
      context_length = 327680; # radiance max-model-len for muse
    };
  };
};
```

## Settings reference

All `1193` leaf paths from `DEFAULT_CONFIG` (sections collapsed to their first path). Type/defaults are the shipped defaults; only declare keys that differ.

### `_config_version`

| Path | Type | Default | Notes |
|---|---|---|---|
| `_config_version` | int | `60` | Config schema version - bump this when adding new required fields |

### `agent`

| Path | Type | Default | Notes |
|---|---|---|---|
| `agent` | section | `{}` | — |
| `agent.agent_cache` | section | `{}` | Per-session AIAgent cache in the gateway. Each entry keeps a warm prompt prefix AND the full transcript: too small re-pays uncached prompts, too large fills the heap. |
| `agent.agent_cache.idle_ttl_secs` | int | `3600` | LRU entry cap evict agents idle this long |
| `agent.agent_cache.max_evictions_per_pass` | int | `16` | Max sessions shed per pass (teardown bursts can't stall the gateway) and the number of most-recently-used sessions the pass never touches. |
| `agent.agent_cache.max_size` | int | `128` | LRU entry cap |
| `agent.agent_cache.memory_high_mb` | str | ``auto`` | LRU entry cap evict agents idle this long Anonymous-RSS budget (MB) above which LRU transcripts are shed (reloaded from disk next turn). "auto" = derive from cgroup memory limit (or total RAM); number = explicit; 0/off = disable the pass. |
| `agent.agent_cache.protect_recent` | int | `8` | — |
| `agent.api_max_retries` | int | `3` | Hermes-level retries for API errors (connection drops, timeouts, 5xx) around the whole call; the SDK also retries (max_retries=2). Set 1 for fast failover to fallbacks; raise for longer hiccups. |
| `agent.audio_input_mode` | str | ``auto`` | opt-in whole-stream cap in s, 0 = off (agent/stream_max_lifetime.py) How user-attached images/audio/video reach the main model (agent/media_input.py). "auto" = native when the model takes it (supports_vision/supports_audio or its catalog; an explicit auxiliary.vision backend keeps images on text), else text; "native" = always attach; "text" = images pre-analyzed by vision_analyze, audio/video left as a path note for a tool. Voice notes keep going through STT; vision_analyze stays a tool regardless. |
| `agent.auto_recovery_cycles` | int | `5` | zstd to official Codex; a bare-400 frame resends as JSON Once api_max_retries AND the fallback chain are spent on a transient outage (5xx, 529, timeouts) with nothing delivered yet, retry this many more cycles (15/30/60/60/60s, Retry-After up to 120s) with a visible countdown; Esc stops it, auth/format/billing/policy never enter. 0 disables. |
| `agent.bot_mode_protocol` | bool | `true` | Bot Mode teammate-messaging protocol section (silent unless desktop Bot Mode manages it). |
| `agent.budget_warning_ratio` | null | `null` | Optional one-time model-visible checkpoint warning before a finite turn cap is exhausted. null = off; set a ratio strictly between 0 and 1 (for example, 0.75). |
| `agent.build_wait_timeout` | int | `600` | Max seconds a submitted prompt waits for the deferred agent build (MCP discovery, model metadata, skills scan) before failing visibly. The prompt is delivered as soon as the build completes (progress notice past 30s), so this only fires on a hung build. Raise for many slow/unreachable MCP servers. See #63078. |
| `agent.clarify_timeout` | int | `90` | Max seconds any surface (CLI, TUI/Desktop, messaging gateway) blocks an agent awaiting a clarify-tool reply; then it unblocks with "[user did not respond within Xm]". 0 or less = unlimited. Resolved by approval/clarify_gateway.py::resolve_clarify_timeout (a legacy top-level ``clarify.timeout`` still wins when explicitly set). 90s: an unanswered question must not hold the turn (and the chat) for long. A user who writes anything instead of answering cancels the question at once and their message runs. |
| `agent.codex_request_compression` | bool | `true` | zstd to official Codex; a bare-400 frame resends as JSON |
| `agent.coding_context` | str | ``auto`` | Coding posture: on interactive coding surfaces (CLI, TUI, desktop, ACP) in a code workspace, add a coding brief + live git/workspace snapshot to the system prompt (agent/coding_context.py). "auto" = prompt-only when interactive AND cwd is a code workspace (toolsets untouched, messaging platforms unaffected); "focus" = auto + collapse toolset to the lean coding set (+ enabled MCP servers) + demote non-coding skill categories to names-only (explicit opt-in); "on" = force everywhere; "off" = disable. |
| `agent.coding_instructions` | str | ```` | Standing operator instructions (string or list) appended to the coding brief as an extra stable system block — project-wide workflow rules, e.g. "Don't run tsc/lint until I approve." Cache-safe: takes effect next session. |
| `agent.cron_drain_timeout` | int | `30` | Floor under the stop()/drain wait (seconds) for cron jobs and api_server runs. Interrupted chat turns resume on the next message, but an interrupted cron run is recorded as a permanent failure and an interrupted /v1 run fails its waiting caller, so neither may inherit restart_drain_timeout's 0 (#82161, #132989). Clamped to the shutdown-watchdog leash minus teardown headroom (~50s unless TimeoutStopSec is raised). 0 = opt out. |
| `agent.daybreak` | bool | `false` | opt-in; only catalog-listed Codex models (agent/codex_service_tiers.py) |
| `agent.disabled_toolsets` | list | `[]` | — |
| `agent.empty_response_guard` | section | `{}` | Empty-response retry guard. Empty retries re-send the full input at full price; this stops re-billing deterministic empties (unsignaled refusals, zero output tokens) while failing open on ambiguous evidence (missing usage, any tokens, model/provider change). |
| `agent.empty_response_guard.cost_threshold_usd` | float | `0.25` | False = legacy fixed 3 retries unconditionally When one empty attempt's estimated input cost >= this USD, the streak's retry budget drops from 3 to 1. Unknown pricing / missing usage leaves it untouched. |
| `agent.empty_response_guard.enabled` | bool | `true` | False = legacy fixed 3 retries unconditionally |
| `agent.environment_hint` | str | ```` | Embedder-supplied text appended to the system prompt's environment-hints block, so a host wrapping Hermes (sandbox runner, managed platform) can describe proxy/credential/ mount layout without editing SOUL.md. Env HERMES_ENVIRONMENT_HINT overrides it. |
| `agent.environment_probe` | bool | `true` | Toolchain probe: surfaces Python/pip/uv/PEP-668 state in the system prompt only when something non-default is detected (no pip module, pip/python mismatch, PEP 668 without uv); zero tokens when clean. Skipped for docker/modal/ssh backends (own probe). |
| `agent.execution_guidance` | str | ``auto`` | Execution-discipline prompt block (tool persistence, tools for arithmetic/system facts, read-back after external writes, count reconciliation, literal identifiers, verification-gated completion). Chosen once per session by model name (byte-stable). "auto" = gpt/codex/grok/deepseek/kimi/qwen/glm/minimax/mimo/mistral; true/false = force; or a list of model-name substrings. |
| `agent.fast_auto_seconds` | int | `60` | — |
| `agent.gateway_auto_continue_freshness` | int | `3600` | Freshness window (seconds) for the auto-continue note. After a crash/restart mid-run the next user message gets "[System note: your previous turn was interrupted...]" prepended; only when the last persisted transcript row is younger than this, so stale markers don't revive an unrelated old task. Covers gateway_timeout (1800) plus slack. 0 = always inject. |
| `agent.gateway_notify_interval` | int | `180` | "Still working" status interval (seconds); 0 = off. Lower = faster feedback, more noise; 180 catches spinning weak-model runs before users /restart. |
| `agent.gateway_startup_restore_drain_timeout` | int | `30` | Max seconds the gateway waits for boot auto-resume turns before releasing the startup-restore inbound gate (all inbound is QUEUED while shut, so one long resumed turn would leave every channel unanswered). On timeout the gate opens and the resume keeps running in the background; duplicate-agent protection is unaffected because the resume slot is claimed synchronously first. 0 = wait forever. |
| `agent.gateway_startup_warmup_timeout` | int | `20` | Max seconds the boot turn-machinery warm-up (run_agent import graph, tool schemas + availability probes, context-file tier) may hold the inbound gate shut, so an early message isn't served with a skeleton system prompt. On timeout the gate opens and warm-up finishes in the background. 0 = disable warm-up (lazy init). |
| `agent.gateway_timeout` | int | `1800` | Gateway inactivity timeout (seconds). Only fires when the agent is completely idle — not while calling tools or receiving API responses. 0 = unlimited. |
| `agent.gateway_timeout_warning` | int | `900` | Inactivity warning (seconds), once per run before gateway_timeout; no interrupt. 0 = off. |
| `agent.gateway_turn_lease_timeout` | int | `5` | Max seconds an alias routing key waits for the active turn holding the same session lease; on expiry the message is rejected with a resend notice. Keep short: Telegram dispatches sequentially, so a waiter delays unrelated topics. Non-positive -> 5s. |
| `agent.image_input_mode` | str | ``auto`` | opt-in whole-stream cap in s, 0 = off (agent/stream_max_lifetime.py) How user-attached images/audio/video reach the main model (agent/media_input.py). "auto" = native when the model takes it (supports_vision/supports_audio or its catalog; an explicit auxiliary.vision backend keeps images on text), else text; "native" = always attach; "text" = images pre-analyzed by vision_analyze, audio/video left as a path note for a tool. Voice notes keep going through STT; vision_analyze stays a tool regardless. |
| `agent.intent_ack_continuation` | str | ``auto`` | When the model narrates an action ("I'll go check the logs...") but emits no tool call, inject a "continue now, execute the tools" nudge and loop (max 2 nudges/turn). Corrective sibling of tool_use_enforcement. "auto" = codex_responses api_mode only; true = all api_modes (fixes Gemini/Claude "stops after stating intent"); false = never; or a list of model-name substrings. |
| `agent.local_stream_stale_timeout` | int | `900` | Stale-stream ceiling (s) for local providers (Ollama, oMLX, llama-cpp) when the base stale timeout is at its 180s default, so a wedged local server eventually trips the detector instead of hanging forever. Env HERMES_LOCAL_STREAM_STALE_TIMEOUT overrides. |
| `agent.max_turns` | null | `null` | Turn cap. null = unlimited (default; caps caused silent mid-task truncation). Positive int caps; "none"/"unlimited"/"inf"/0/-1 also mean unlimited (resolve_turn_limit). |
| `agent.max_verify_nudges` | int | `3` | Max consecutive `pre_verify` "continue" nudges per turn (hooks can't trap the loop). |
| `agent.offline_wait_minutes` | int | `360` | this machine can't reach the provider: wait, then continue. 0 = off |
| `agent.parallel_tool_call_guidance` | bool | `true` | Prompt block for all models steering independent tool calls (reads, searches, fetches, read-only commands) into one batched turn; the runtime already runs them concurrently. ~70 cached tokens. False disables. |
| `agent.reasoning_echo` | bool | `false` | Stored reasoning is replayed to every provider that can read it by default. This flag only adds the must-echo " " pad on reasoning-less tool-call turns, which DeepSeek, Kimi/Moonshot and Xiaomi MiMo require (auto-detected by provider name/host). Set `reasoning_echo: true` on a `model:` or `fallback_providers:` entry for a custom gateway proxying one of them. Strict providers (Mistral, Groq, Cerebras) never get the field. |
| `agent.reasoning_overrides` | dict | `{}` | Model name (any reasonable spelling) -> effort level; overrides agent.reasoning_effort when the current model matches. Edit in config.yaml (no CLI support: dots in keys). |
| `agent.reconnect_attention_after` | int | `7200` | Seconds of continuous reconnect failure before a platform gets needs_attention flagged in gateway status (`hermes status` / fleet monitoring). Retries never stop — a signal, not a circuit breaker. 0 = disable. |
| `agent.restart_after_turn_timeout` | int | `1800` | In-band restart (/restart, SIGUSR1, `hermes update`) is "restart when idle": the gateway keeps serving (new turns, notices, delegation completions) and restarts at the first moment no work is in flight. Live work is never interrupted on a timer: each time this many seconds pass with work still running, a WARNING names every unit and the wait continues. Only a forced restart (`pause-for-update` with force) or SIGTERM stops live work. |
| `agent.restart_drain_timeout` | int | `0` | Force-interrupt budget (seconds) once gateway stop()/drain has begun (SIGTERM, and the final phase of in-band restart). 0 = interrupt immediately. Keep under systemd TimeoutStopSec or risk SIGKILL mid-cleanup; for /restart prefer restart_after_turn_timeout so turns finish BEFORE stop(). |
| `agent.run_budget_seconds` | null | `null` | Wall-clock budget (seconds) per run. null = off. When set: one-time wrap-up notice at 80% elapsed; implicit provider stale timeouts capped to remaining budget. CLI equivalent: `hermes chat --run-budget N`. |
| `agent.sanitizer_heal_escalation_threshold` | int | `3` | Transcript-sanitiser heal escalation: after this many pre-send heal passes within a 10-minute window, log one ERROR and queue a ONE-TIME out-of-band notice pointing at /debug share or `hermes doctor` (status channel only; prompt cache untouched). 0 = no escalation (per-window WARNINGs still fire). See #96870. |
| `agent.service_tier` | str | ```` | Fast mode: "" / "normal" (off), "fast" (always), "auto" (first fast_auto_seconds of every turn), "cold" (first turn of a session only). |
| `agent.session_stall_timeout` | int | `300` | Session stall watchdog (seconds): RECOVERY notifier for an in-process AIAgent with an adapter-queued follow-up while its activity clock is stale — NOT a general stall detector (ignores startup restore, build sentinels, leases, debounce, other processes; scan cadence per AIAgent). Notify-only: tells the user to try /new. Distinct from gateway_timeout (kills the turn) and gateway_notify_interval. 0 = disable. See #76354. |
| `agent.stall_guards` | bool | `true` | Anti-stall guards: (1) identical-call loop breaker appends a notice when the same tool is called 3+ times with identical args AND results (never blocks; pollers like `process` exempt); (2) continue-intent extension of empty-response recovery re-prompts once when the model says it will continue but takes no action. False disables both. |
| `agent.stream_drain_timeout` | float | `2.0` | this machine can't reach the provider: wait, then continue. 0 = off Seconds the Codex/Responses stream may keep reading after its terminal frame so the relay finalizer can run. Relays that never close the SSE socket after response.completed would otherwise wedge the turn until the idle watchdog discards the already-billed response (#103864). 0 skips the drain. Well-behaved endpoints close immediately and never wait this long. |
| `agent.stream_max_lifetime` | int | `0` | opt-in whole-stream cap in s, 0 = off (agent/stream_max_lifetime.py) |
| `agent.task_completion_guidance` | bool | `true` | "Finish the job" prompt block for all models: don't stop at a stub, never fabricate output when the real path is blocked. ~80 cached tokens. False disables. |
| `agent.text_verbosity` | str | ```` | Responses-only `text.verbosity` (never chat_completions): "" = not sent, or low \| medium \| high. |
| `agent.tool_use_enforcement` | str | ``auto`` | opt-in; only catalog-listed Codex models (agent/codex_service_tiers.py) System-prompt guidance telling the model to call tools instead of describing actions. "auto" = gpt/codex models; true/false = force for all models; or a list of model-name substrings (e.g. ["gpt", "codex", "gemini", "qwen"]). |
| `agent.turn_liveness` | section | `{}` | Turn liveness watchdog: a turn with no observable progress for `timeout_s` seconds is logged, force-interrupted so the UI can retry, and its lease stops renewing so stale-turn cleanup can reclaim the session even if the interrupt can't unwind a wedged frame. timeout_s <= 0 disables; poll_s = sampling interval. Invalid values (NaN, Inf, non-positive poll) warn and fall back to defaults. See agent/turn_liveness.py. |
| `agent.turn_liveness.poll_s` | float | `15.0` | Turn liveness watchdog: a turn with no observable progress for `timeout_s` seconds is logged, force-interrupted so the UI can retry, and its lease stops renewing so stale-turn cleanup can reclaim the session even if the interrupt can't unwind a wedged frame. timeout_s <= 0 disables; poll_s = sampling interval. Invalid values (NaN, Inf, non-positive poll) warn and fall back to defaults. See agent/turn_liveness.py. |
| `agent.turn_liveness.timeout_s` | float | `600.0` | Turn liveness watchdog: a turn with no observable progress for `timeout_s` seconds is logged, force-interrupted so the UI can retry, and its lease stops renewing so stale-turn cleanup can reclaim the session even if the interrupt can't unwind a wedged frame. timeout_s <= 0 disables; poll_s = sampling interval. Invalid values (NaN, Inf, non-positive poll) warn and fall back to defaults. See agent/turn_liveness.py. |
| `agent.verify_guidance` | bool | `true` | When verify-on-stop finds edits without fresh verification evidence, add guidance for creative UI work (no broad tsc/lint/test before visual approval) and clean-diff expectations. false = keep the evidence nudge terse. |
| `agent.verify_on_stop` | bool | `false` | Verification closure: after code edits in a workspace, refuse a final answer until fresh verification evidence exists or the agent explains why it can't check (bounded loop, passive ledger). False (default) because the nudges proved more noise than signal; true = force on everywhere; "auto" = on for interactive coding surfaces and programmatic callers, off for messaging surfaces. Doc/markdown/skill-only edits never fire. |
| `agent.video_input_mode` | str | ``auto`` | opt-in whole-stream cap in s, 0 = off (agent/stream_max_lifetime.py) How user-attached images/audio/video reach the main model (agent/media_input.py). "auto" = native when the model takes it (supports_vision/supports_audio or its catalog; an explicit auxiliary.vision backend keeps images on text), else text; "native" = always attach; "text" = images pre-analyzed by vision_analyze, audio/video left as a path note for a tool. Voice notes keep going through STT; vision_analyze stays a tool regardless. |

### `approvals`

| Path | Type | Default | Notes |
|---|---|---|---|
| `approvals` | section | `{}` | Approvals for dangerous commands. mode: manual (always prompt) \| smart (aux LLM auto-approves low-risk) \| off (= --yolo) cron_mode / single_query_mode / unattended_mode: deny \| approve — what to do when a cron job, a -q session (HERMES_INTERACTIVE=1 but nobody to answer), an unattended platform (webhook, msgraph_webhook, api_server) or a Kanban/process/delegation wake turn hits one. deny blocks instantly (and, except a person's own -q, refuses gh pr merge, gh api writes, a push to main) instead of waiting out the timeout and failing closed. timeout: seconds before an unanswered prompt fails closed (CLI and gateway). 60s proved too tight for Telegram/Discord push notifications, hence 300. |
| `approvals.approvers` | list | `[`*`]` | Who may answer a chat approval/slash confirm/clarify: ["*"] any admitted member; [] requester + admins (+ ids). |
| `approvals.approvers_only` | bool | `false` | opt-in: exec approvals need a listed approver/admin, never just the requester (peer bot) |
| `approvals.cron_mode` | str | ``deny`` | Discord buttons stay clickable (min 30 s, cap MAX_SAFE_TIMEOUT_S) |
| `approvals.denial_breaker_threshold` | int | `3` | After this many consecutive guardian DENYs in a session, the deny message escalates to a hard-stop (report to user / ask for /approve). Approval resets; 0 off. |
| `approvals.deny` | list | `[]` | Case-insensitive fnmatch globs against terminal commands; a match blocks even under --yolo / mode=off. Quote in YAML when starting with * or containing {}/!/: e.g. "git push --force*". |
| `approvals.destructive_slash_confirm` | bool | `true` | /clear, /new, /reset, /undo confirm before discarding state (Approve Once / Always Approve / Cancel via approval.slash_confirm; native buttons on Telegram/Discord/Slack). "Always Approve" → false; HERMES_TUI_NO_CONFIRM=1 skips the TUI modal. |
| `approvals.discord_prompt_timeout` | int | `300` | Discord buttons stay clickable (min 30 s, cap MAX_SAFE_TIMEOUT_S) |
| `approvals.mcp_reload_confirm` | bool | `true` | opt-in: exec approvals need a listed approver/admin, never just the requester (peer bot) /reload mcp confirms before rebuilding the MCP tool set (it invalidates the prompt cache). "Always Approve" → false. |
| `approvals.mode` | str | ``smart`` | single_query_mode — what to do when a single-query (-q) session hits a dangerous command. -q runs export HERMES_INTERACTIVE=1 (for interactive sudo prompts) but have NO user waiting to answer approval prompts — an unanswered prompt just waits the full timeout then fails closed, so the agent is forced to work around the block (often via execute_code). This setting makes that intent explicit: deny — block the command and let the agent find another way (default, safe; mirrors cron_mode deny) approve — auto-approve all dangerous commands in single-query mode These surfaces bind a session platform like chat gateways do, but have no send_exec_approval and no /approve channel — a pending approval there just blocks for the full timeout with nobody to answer (#37284, #87509): deny — block the command instantly and let the agent find another way (default, safe; mirrors cron_mode deny) approve — auto-approve all dangerous commands on unattended platforms |
| `approvals.single_query_mode` | str | ``deny`` | — |
| `approvals.smart_policy` | str | ```` | Extra rules appended to the smart-approval guardian's SYSTEM prompt, e.g. "Always ESCALATE commands touching /etc". |
| `approvals.timeout` | int | `300` | — |
| `approvals.unattended_mode` | str | ``deny`` | — |

### `attachments`

| Path | Type | Default | Notes |
|---|---|---|---|
| `attachments` | section | `{}` | Where the TUI/desktop gateway stages session file attachments (uploads, pasted text). "hermes-home" (default) keeps <profile home>/attachments — the dir container backends bind-mount, so @file: refs resolve in the sandbox (#76577). "workspace" opts into <session workspace>/.hermes/attachments: staging lands inside the allowed ref root, so the same profile's agent can always read its own attachments back (#110662). Read per profile from that profile's config; a remote (ssh) workspace keeps the profile home dir either way. |
| `attachments.storage` | str | ``hermes-home`` | — |

### `auth`

| Path | Type | Default | Notes |
|---|---|---|---|
| `auth` | section | `{}` | Login policy (credentials themselves live in auth.json / .env). |
| `auth.adopt_external_logins` | bool | `true` | Login policy (credentials themselves live in auth.json / .env). Borrow and refresh the Codex CLI (~/.codex/auth.json) and Claude Code (~/.claude/.credentials.json) logins automatically when Hermes has no usable login of its own. Their refresh tokens are single-use and rotate, so two programs on one login can log each other out; set false to make Hermes use only its own logins (`hermes auth add <provider>`). `hermes auth add openai-codex` still offers the import interactively. |
| `auth.codex_login_flow` | str | ``device_code`` | How `hermes auth add openai-codex` / `hermes model` sign in to OpenAI Codex. "device_code" (default): open a URL, enter a code. "browser": authorization-code + PKCE on the loopback listener http://localhost:1455/auth/callback (the redirect OpenAI registered for the Codex client) — for organizations that disable the device-code grant. Falls back to device code when that port is busy. `hermes auth add openai-codex --browser` opts in for one login without changing this key. |

### `auxiliary`

| Path | Type | Default | Notes |
|---|---|---|---|
| `auxiliary` | section | `{}` | Auxiliary model config — provider/model per side task. provider "auto" = auto-detect; empty model = provider's default aux model; all tasks fall back to openrouter:google/gemini-3-flash-preview when the configured provider is unavailable. extra_body is forwarded verbatim as request body fields for that task, e.g. OpenRouter routing prefs / Pareto Code floor: auxiliary: compression: extra_body: provider: {order: [anthropic, google], sort: throughput} # or price \| latency plugins: [{id: pareto-router, min_coding_score: 0.5}] Each task is independent — main-agent provider_routing and openrouter.min_coding_score do NOT propagate to aux calls by design. |
| `auxiliary.approval` | section | `{}` | classifier — a fast/cheap model is recommended |
| `auxiliary.approval.api_key` | str | ```` | — |
| `auxiliary.approval.base_url` | str | ```` | — |
| `auxiliary.approval.extra_body` | dict | `{}` | — |
| `auxiliary.approval.model` | str | ```` | — |
| `auxiliary.approval.provider` | str | ``auto`` | — |
| `auxiliary.approval.reasoning_effort` | str | ```` | — |
| `auxiliary.approval.timeout` | int | `30` | — |
| `auxiliary.background_review` | section | `{}` | important-mail 0-10 scorer; high-volume, small model fine Post-turn self-improvement fork (save memory / patch skill). "auto" = main model replaying the full conversation (warm cache); other models replay a compact digest (~3-5x cheaper). enabled=false skips auto spawns (/refine still works). An explicit max_input_tokens caps the SUM of replayed input tokens over the review loop (iterations capped at 16); the loop stops before crossing it. When unset, the runtime derives a budget from the active model context window. <= 0 = unlimited. reasoning_effort is IGNORED while the review stays on the main model: the fork inherits the conversation's reasoning config verbatim so its request bytes keep the parent's warm prompt-cache prefix (#30532). Set provider/model below to route the review to another model if you want a different effort level; a one-time warning says so when the key is set. |
| `auxiliary.background_review.api_key` | str | ```` | — |
| `auxiliary.background_review.base_url` | str | ```` | — |
| `auxiliary.background_review.enabled` | bool | `true` | important-mail 0-10 scorer; high-volume, small model fine Post-turn self-improvement fork (save memory / patch skill). "auto" = main model replaying the full conversation (warm cache); other models replay a compact digest (~3-5x cheaper). enabled=false skips auto spawns (/refine still works). An explicit max_input_tokens caps the SUM of replayed input tokens over the review loop (iterations capped at 16); the loop stops before crossing it. When unset, the runtime derives a budget from the active model context window. <= 0 = unlimited. reasoning_effort is IGNORED while the review stays on the main model: the fork inherits the conversation's reasoning config verbatim so its request bytes keep the parent's warm prompt-cache prefix (#30532). Set provider/model below to route the review to another model if you want a different effort level; a one-time warning says so when the key is set. |
| `auxiliary.background_review.extra_body` | dict | `{}` | — |
| `auxiliary.background_review.model` | str | ```` | — |
| `auxiliary.background_review.provider` | str | ``auto`` | — |
| `auxiliary.background_review.reasoning_effort` | str | ```` | — |
| `auxiliary.background_review.timeout` | int | `120` | — |
| `auxiliary.compression` | section | `{}` | web_extract, session_search, skills_hub: no aux LLM any more, leftover blocks are ignored. Compression: raise timeout for local models. no_progress_timeout: seconds a streamed call goes without a substantive chunk before it fails fast into retry/fallback; None = built-in 60s default. Independent of "timeout" (the overall request budget). See #108104. |
| `auxiliary.compression.api_key` | str | ```` | — |
| `auxiliary.compression.base_url` | str | ```` | — |
| `auxiliary.compression.extra_body` | dict | `{}` | — |
| `auxiliary.compression.model` | str | ```` | — |
| `auxiliary.compression.no_progress_timeout` | null | `null` | — |
| `auxiliary.compression.provider` | str | ``auto`` | — |
| `auxiliary.compression.reasoning_effort` | str | ```` | — |
| `auxiliary.compression.timeout` | int | `120` | — |
| `auxiliary.curator` | section | `{}` | 1-2 sentence profile blurb; short, cheap /goal satisfaction + contract drafting; JSON calls Group Chat routing "auto": who answers; fast/cheap model OK Curator skill-usage review can take minutes on reasoning models (umbrellas over hundreds of skills); route cheaper via `hermes model` → auxiliary → Curator. |
| `auxiliary.curator.api_key` | str | ```` | — |
| `auxiliary.curator.base_url` | str | ```` | — |
| `auxiliary.curator.extra_body` | dict | `{}` | — |
| `auxiliary.curator.model` | str | ```` | — |
| `auxiliary.curator.provider` | str | ``auto`` | — |
| `auxiliary.curator.reasoning_effort` | str | ```` | — |
| `auxiliary.curator.timeout` | int | `600` | — |
| `auxiliary.free_only` | bool | `false` | When true, the auto-chain's OpenRouter step is skipped unless the fallback model ends in ":free" — a PAID lane is never used for background aux traffic even with OPENROUTER_API_KEY set. |
| `auxiliary.goal_judge` | section | `{}` | 1-2 sentence profile blurb; short, cheap /goal satisfaction + contract drafting; JSON calls |
| `auxiliary.goal_judge.api_key` | str | ```` | — |
| `auxiliary.goal_judge.base_url` | str | ```` | — |
| `auxiliary.goal_judge.extra_body` | dict | `{}` | — |
| `auxiliary.goal_judge.model` | str | ```` | — |
| `auxiliary.goal_judge.provider` | str | ``auto`` | — |
| `auxiliary.goal_judge.reasoning_effort` | str | ```` | — |
| `auxiliary.goal_judge.timeout` | int | `60` | — |
| `auxiliary.group_router` | section | `{}` | 1-2 sentence profile blurb; short, cheap /goal satisfaction + contract drafting; JSON calls Group Chat routing "auto": who answers; fast/cheap model OK |
| `auxiliary.group_router.api_key` | str | ```` | — |
| `auxiliary.group_router.base_url` | str | ```` | — |
| `auxiliary.group_router.extra_body` | dict | `{}` | — |
| `auxiliary.group_router.model` | str | ```` | — |
| `auxiliary.group_router.provider` | str | ``auto`` | — |
| `auxiliary.group_router.reasoning_effort` | str | ```` | — |
| `auxiliary.group_router.timeout` | int | `20` | — |
| `auxiliary.kanban_decomposer` | section | `{}` | — |
| `auxiliary.kanban_decomposer.api_key` | str | ```` | — |
| `auxiliary.kanban_decomposer.base_url` | str | ```` | — |
| `auxiliary.kanban_decomposer.extra_body` | dict | `{}` | — |
| `auxiliary.kanban_decomposer.model` | str | ```` | — |
| `auxiliary.kanban_decomposer.provider` | str | ``auto`` | — |
| `auxiliary.kanban_decomposer.reasoning_effort` | str | ```` | — |
| `auxiliary.kanban_decomposer.timeout` | int | `180` | — |
| `auxiliary.mcp` | section | `{}` | — |
| `auxiliary.mcp.api_key` | str | ```` | — |
| `auxiliary.mcp.base_url` | str | ```` | — |
| `auxiliary.mcp.extra_body` | dict | `{}` | — |
| `auxiliary.mcp.model` | str | ```` | — |
| `auxiliary.mcp.provider` | str | ``auto`` | — |
| `auxiliary.mcp.reasoning_effort` | str | ```` | — |
| `auxiliary.mcp.timeout` | int | `30` | — |
| `auxiliary.memory_query_rewrite` | section | `{}` | — |
| `auxiliary.memory_query_rewrite.api_key` | str | ```` | — |
| `auxiliary.memory_query_rewrite.base_url` | str | ```` | — |
| `auxiliary.memory_query_rewrite.extra_body` | dict | `{}` | — |
| `auxiliary.memory_query_rewrite.model` | str | ```` | — |
| `auxiliary.memory_query_rewrite.provider` | str | ``auto`` | — |
| `auxiliary.memory_query_rewrite.timeout` | int | `8` | — |
| `auxiliary.moa_aggregator` | section | `{}` | — |
| `auxiliary.moa_aggregator.api_key` | str | ```` | — |
| `auxiliary.moa_aggregator.base_url` | str | ```` | — |
| `auxiliary.moa_aggregator.extra_body` | dict | `{}` | — |
| `auxiliary.moa_aggregator.model` | str | ```` | — |
| `auxiliary.moa_aggregator.provider` | str | ``auto`` | — |
| `auxiliary.moa_aggregator.timeout` | int | `900` | — |
| `auxiliary.moa_reference` | section | `{}` | No reasoning_effort on MoA blocks by design — configured PER SLOT in the preset (moa.presets.<name>.reference_models[].reasoning_effort / aggregator.reasoning_effort). |
| `auxiliary.moa_reference.api_key` | str | ```` | — |
| `auxiliary.moa_reference.base_url` | str | ```` | — |
| `auxiliary.moa_reference.extra_body` | dict | `{}` | — |
| `auxiliary.moa_reference.model` | str | ```` | — |
| `auxiliary.moa_reference.provider` | str | ``auto`` | — |
| `auxiliary.moa_reference.timeout` | int | `900` | — |
| `auxiliary.monitor` | section | `{}` | important-mail 0-10 scorer; high-volume, small model fine |
| `auxiliary.monitor.api_key` | str | ```` | — |
| `auxiliary.monitor.base_url` | str | ```` | — |
| `auxiliary.monitor.extra_body` | dict | `{}` | — |
| `auxiliary.monitor.model` | str | ```` | — |
| `auxiliary.monitor.provider` | str | ``auto`` | — |
| `auxiliary.monitor.reasoning_effort` | str | ```` | — |
| `auxiliary.monitor.timeout` | int | `60` | — |
| `auxiliary.openrouter_model` | str | ```` | Override the auto-chain's OpenRouter fallback model (default google/gemini-3.6-flash, PAID). Pair e.g. "nvidia/nemotron-3-ultra-550b-a55b:free" with free_only: true. A one-time WARNING is logged whenever a non-":free" model is engaged. |
| `auxiliary.profile_describer` | section | `{}` | 1-2 sentence profile blurb; short, cheap |
| `auxiliary.profile_describer.api_key` | str | ```` | — |
| `auxiliary.profile_describer.base_url` | str | ```` | — |
| `auxiliary.profile_describer.extra_body` | dict | `{}` | — |
| `auxiliary.profile_describer.model` | str | ```` | — |
| `auxiliary.profile_describer.provider` | str | ``auto`` | — |
| `auxiliary.profile_describer.reasoning_effort` | str | ```` | — |
| `auxiliary.profile_describer.timeout` | int | `60` | — |
| `auxiliary.review` | section | `{}` | classifier — a fast/cheap model is recommended /review reviewer: a full subagent on the async delegation rail, credentials resolved like delegation.provider pins. "auto" + "" = main agent's model. api_mode forces transport: chat_completions \| anthropic_messages \| codex_responses. |
| `auxiliary.review.api_key` | str | ```` | classifier — a fast/cheap model is recommended /review reviewer: a full subagent on the async delegation rail, credentials resolved like delegation.provider pins. "auto" + "" = main agent's model. api_mode forces transport: chat_completions \| anthropic_messages \| codex_responses. |
| `auxiliary.review.api_mode` | str | ```` | classifier — a fast/cheap model is recommended /review reviewer: a full subagent on the async delegation rail, credentials resolved like delegation.provider pins. "auto" + "" = main agent's model. api_mode forces transport: chat_completions \| anthropic_messages \| codex_responses. |
| `auxiliary.review.base_url` | str | ```` | classifier — a fast/cheap model is recommended /review reviewer: a full subagent on the async delegation rail, credentials resolved like delegation.provider pins. "auto" + "" = main agent's model. api_mode forces transport: chat_completions \| anthropic_messages \| codex_responses. |
| `auxiliary.review.model` | str | ```` | classifier — a fast/cheap model is recommended /review reviewer: a full subagent on the async delegation rail, credentials resolved like delegation.provider pins. "auto" + "" = main agent's model. api_mode forces transport: chat_completions \| anthropic_messages \| codex_responses. |
| `auxiliary.review.provider` | str | ``auto`` | classifier — a fast/cheap model is recommended /review reviewer: a full subagent on the async delegation rail, credentials resolved like delegation.provider pins. "auto" + "" = main agent's model. api_mode forces transport: chat_completions \| anthropic_messages \| codex_responses. |
| `auxiliary.stream_only_base_urls` | list | `[]` | Endpoints that reject NON-streaming chat (HTTP 400): aux calls are sent with stream=True and aggregated. Case-insensitive URL substrings; some vendor endpoints are always stream-only. |
| `auxiliary.title_generation` | section | `{}` | prefer_fast_model opts in to the provider fast tier; auto otherwise = main model. |
| `auxiliary.title_generation.api_key` | str | ```` | — |
| `auxiliary.title_generation.base_url` | str | ```` | — |
| `auxiliary.title_generation.enabled` | bool | `true` | — |
| `auxiliary.title_generation.extra_body` | dict | `{}` | — |
| `auxiliary.title_generation.language` | str | ```` | — |
| `auxiliary.title_generation.model` | str | ```` | — |
| `auxiliary.title_generation.model_upgrade_enabled` | bool | `true` | False = keep the instant derived title, never call a model |
| `auxiliary.title_generation.prefer_fast_model` | bool | `false` | — |
| `auxiliary.title_generation.provider` | str | ``auto`` | False = keep the instant derived title, never call a model session_search no longer uses an aux LLM (#27590); leftover auxiliary.session_search is ignored. |
| `auxiliary.title_generation.reasoning_effort` | str | ```` | — |
| `auxiliary.title_generation.timeout` | int | `30` | — |
| `auxiliary.transient_retries` | int | `2` | Same-provider retries for a transient blip (reset/timeout/5xx/408) on ANY aux call before falling back; clamped [0,6]. Matters for pinned calls (MoA advisors) where provider fallback is not meaningful recovery. |
| `auxiliary.triage_specifier` | section | `{}` | agent/voice_turn_route.py; "" = session's Kanban: triage_specifier expands a Triage one-liner into a spec; kanban_decomposer a JSON graph. |
| `auxiliary.triage_specifier.api_key` | str | ```` | — |
| `auxiliary.triage_specifier.base_url` | str | ```` | — |
| `auxiliary.triage_specifier.extra_body` | dict | `{}` | — |
| `auxiliary.triage_specifier.model` | str | ```` | — |
| `auxiliary.triage_specifier.provider` | str | ``auto`` | — |
| `auxiliary.triage_specifier.reasoning_effort` | str | ```` | — |
| `auxiliary.triage_specifier.timeout` | int | `120` | — |
| `auxiliary.tts_audio_tags` | section | `{}` | — |
| `auxiliary.tts_audio_tags.api_key` | str | ```` | — |
| `auxiliary.tts_audio_tags.base_url` | str | ```` | — |
| `auxiliary.tts_audio_tags.extra_body` | dict | `{}` | — |
| `auxiliary.tts_audio_tags.model` | str | ```` | — |
| `auxiliary.tts_audio_tags.provider` | str | ``auto`` | — |
| `auxiliary.tts_audio_tags.reasoning_effort` | str | ```` | — |
| `auxiliary.tts_audio_tags.timeout` | int | `30` | — |
| `auxiliary.vision` | section | `{}` | Per-task blocks share one shape (_aux): provider "auto" = inherit the main model; base_url overrides provider; api_key falls back to OPENAI_API_KEY (OpenAI hosts only); reasoning_effort: none\|minimal\|low\|medium\|high\|xhigh\|max\|ultra ("" = provider default); extra_body = OpenAI-compatible request fields. Vision: download_timeout = image HTTP download (s). |
| `auxiliary.vision.api_key` | str | ```` | — |
| `auxiliary.vision.base_url` | str | ```` | — |
| `auxiliary.vision.download_timeout` | int | `30` | — |
| `auxiliary.vision.extra_body` | dict | `{}` | — |
| `auxiliary.vision.model` | str | ```` | — |
| `auxiliary.vision.provider` | str | ``auto`` | — |
| `auxiliary.vision.reasoning_effort` | str | ```` | — |
| `auxiliary.vision.timeout` | int | `120` | — |
| `auxiliary.voice_chat` | section | `{}` | agent/voice_turn_route.py; "" = session's |
| `auxiliary.voice_chat.api_key` | str | ```` | — |
| `auxiliary.voice_chat.base_url` | str | ```` | — |
| `auxiliary.voice_chat.extra_body` | dict | `{}` | — |
| `auxiliary.voice_chat.model` | str | ```` | — |
| `auxiliary.voice_chat.provider` | str | ``auto`` | — |
| `auxiliary.voice_chat.reasoning_effort` | str | ``none`` | agent/voice_turn_route.py; "" = session's |
| `auxiliary.voice_chat.timeout` | int | `120` | — |

### `bedrock`

| Path | Type | Default | Notes |
|---|---|---|---|
| `bedrock` | section | `{}` | AWS Bedrock; only used when model.provider is "bedrock". |
| `bedrock.discovery` | section | `{}` | AWS Bedrock; only used when model.provider is "bedrock". empty = AWS_REGION env var → us-east-1 |
| `bedrock.discovery.enabled` | bool | `true` | auto-discover models via ListFoundationModels |
| `bedrock.discovery.provider_filter` | list | `[]` | auto-discover models via ListFoundationModels restrict to these providers, e.g. ["anthropic", "amazon"] |
| `bedrock.discovery.refresh_interval` | int | `3600` | auto-discover models via ListFoundationModels restrict to these providers, e.g. ["anthropic", "amazon"] cache discovery results (seconds) |
| `bedrock.guardrail` | section | `{}` | Bedrock Guardrails: create one in the console, then set ID and version. https://docs.aws.amazon.com/bedrock/latest/userguide/guardrails.html |
| `bedrock.guardrail.guardrail_identifier` | str | ```` | e.g. "abc123def456" |
| `bedrock.guardrail.guardrail_version` | str | ```` | e.g. "abc123def456" e.g. "1" or "DRAFT" |
| `bedrock.guardrail.stream_processing_mode` | str | ``async`` | e.g. "abc123def456" e.g. "1" or "DRAFT" "sync" \| "async" |
| `bedrock.guardrail.trace` | str | ``disabled`` | e.g. "abc123def456" e.g. "1" or "DRAFT" "sync" \| "async" "enabled" \| "disabled" \| "enabled_full" |
| `bedrock.region` | str | ```` | AWS Bedrock; only used when model.provider is "bedrock". empty = AWS_REGION env var → us-east-1 |

### `bot_desktop`

| Path | Type | Default | Notes |
|---|---|---|---|
| `bot_desktop` | section | `{}` | Bot Desktop: a headless Xfce screen per profile on the gateway host (Linux), streamed to Hermes Desktop where a human can watch, take over (logins, 2FA, CAPTCHAs) and hand back. `hermes computer-use screen`. |
| `bot_desktop.auto_start` | bool | `false` | Opt-in: start the screen automatically the first time computer_use needs a display on a headless host. Off by default so installing TigerVNC for other reasons never yields a screen nobody asked for; Hermes Desktop's Screen pane offers Start and this toggle. |
| `bot_desktop.geometry` | str | ``1440x900`` | — |
| `bot_desktop.idle_stop_minutes` | int | `30` | Stop a screen nobody has used (no computer_use action, browser spawn, viewer or takeover) for this long, and close a computer_use driver unused as long (it keeps an idle-pausing sandbox awake); both come back on the next use. Idle Xvnc + Xfce hold ~220 MB. 0 keeps both up until stopped. |
| `bot_desktop.min_free_memory_mb` | int | `1536` | Refuse to start below this much free memory (MB), measured on the host or its container cgroup, whichever is tighter. Xvnc + Xfce idle at ~220 MB and a takeover's browser adds 0.5-1 GB, so a screen with one page runs past 1 GB; the kernel OOM killer picks its victim by score, so on a small instance the loser is the dashboard or the gateway rather than the desktop. 0 disables the check. |
| `bot_desktop.placement` | str | ``auto`` | Where the screen (and with it computer_use and the bot's browser) runs. auto follow the terminal backend: inside the docker / ssh / streaming plugin sandbox when one is configured, on the gateway host when terminal.backend is local. A sandbox backend that cannot host a screen (modal, daytona, vercel) REFUSES rather than quietly running the desktop on the host beside the sandbox you chose for the agent. terminal always inside the terminal backend (error when it cannot host one). gateway always on the gateway host, even with a sandbox terminal: the agent's screen, browser and computer_use then act OUTSIDE the terminal sandbox. Explicit opt-in. The sandbox image needs the desktop stack: nousresearch/hermes-sandbox:desktop. |

### `bot_mode`

| Path | Type | Default | Notes |
|---|---|---|---|
| `bot_mode` | section | `{}` | Bot Mode cross-connection relay (bots/relay.py): envelopes queued by message_agent for agents on other connections wait in an on-disk outbox until the Desktop drains them. |
| `bot_mode.envelope_ttl_seconds` | int | `900` | Drain-time TTL (seconds): older envelopes are NOT delivered on drain; the sender gets an error reply (reason 'queued_expired') so a DM can't land hours late as a zombie. 0 = no drain-time expiry (the 6h stale-artifact sweep still applies). |
| `bot_mode.turn_wait_seconds` | int | `120` | How long a second delivery into a busy target profile queues behind the current turn before failing with a structured 'target_busy' error. Deliveries are serialized per profile with a cross-process file lock. |

### `browser`

| Path | Type | Default | Notes |
|---|---|---|---|
| `browser` | section | `{}` | — |
| `browser.allow_private_urls` | bool | `false` | legacy security.allow_private_urls; local/sidecar Chromium ignore it |
| `browser.auto_local_for_private_urls` | bool | `true` | extra Chromium flags for local sessions, e.g. ["--lang=de"] Cloud provider: LAN/localhost URLs open in a local Chromium (ignores allow_private_urls; False refuses) |
| `browser.camofox` | dict | `{}` | CDP supervisor: dialog + frame detection over a persistent WebSocket; active only with a CDP-capable backend (Browserbase, or local Chrome via /browser connect). See apps/docs/content/en/developer-guide/browser-supervisor.md. must_respond \| auto_dismiss \| auto_accept safety auto-dismiss after N seconds under must_respond Read by the `camofox` catalog plugin (Camofox left core). An empty free-form mapping, so `hermes config set browser.camofox.<key>` is accepted and user values are never stripped. |
| `browser.cdp_url` | str | ```` | persistent CDP endpoint for attaching to an existing Chromium/Chrome |
| `browser.chromium_args` | list | `[]` | extra Chromium flags for local sessions, e.g. ["--lang=de"] |
| `browser.command_timeout` | int | `30` | Seconds a local Chromium launch may take to open its DevTools port; a launch always waits at least 120 s (a cold first start unpacks the profile). |
| `browser.dialog_policy` | str | ``must_respond`` | CDP supervisor: dialog + frame detection over a persistent WebSocket; active only with a CDP-capable backend (Browserbase, or local Chrome via /browser connect). See apps/docs/content/en/developer-guide/browser-supervisor.md. must_respond \| auto_dismiss \| auto_accept |
| `browser.dialog_timeout_s` | int | `300` | CDP supervisor: dialog + frame detection over a persistent WebSocket; active only with a CDP-capable backend (Browserbase, or local Chrome via /browser connect). See apps/docs/content/en/developer-guide/browser-supervisor.md. must_respond \| auto_dismiss \| auto_accept safety auto-dismiss after N seconds under must_respond |
| `browser.engine` | str | ``auto`` | legacy security.allow_private_urls; local/sidecar Chromium ignore it Local browser engine. "auto" = Chromium; "lightpanda" = `lightpanda serve` per session (faster navigation, no screenshots); "chrome" is read as "auto". Ignored while a cloud provider, cdp_url or use_real_profile is active. |
| `browser.executable_path` | str | ```` | Chromium binary for local sessions. "" = pm's chromium (`hermes pm install chromium`), the Docker image's build, else a system chromium where pm builds none (Termux). |
| `browser.headed` | bool | `false` | headed: visible Chromium window (local); skips per-turn cleanup, idle reaper still applies |
| `browser.inactivity_timeout` | int | `120` | REMOVAL NOTE: `backend` (built-in browser_* tools vs browser_exec), `snapshot_threshold`, `record_sessions`, `allow_unsafe_evaluate` and `restrict_evaluate` left with the built-in browser tools; browser_exec is the only core browser. Config v52 drops `backend` (an `off` gets a one-time notice) and copies AGENT_BROWSER_* from .env to the keys below; other user values stay untouched. |
| `browser.real_profile_autoclose` | bool | `false` | Windows only: a running Chrome/Edge/Brave locks its cookie DB (the last snapshot is reused; with none yet, a fresh browser runs). When on, the agent ASKS first; on approval it runs `hermes browser close-profile` (kills that profile's browser tree, unsaved tabs lost) so a new session can copy it; no auto-kill. No effect on macOS/Linux, where a running browser only locks the password/autofill DBs, which are skipped (cookies still copy). |
| `browser.real_profile_pin` | str | ```` | Pin WHICH source profile directory is snapshotted for real-profile browsing (e.g. "Profile 2"). Empty = browser's last-used profile, which on multi-profile machines can hand the agent the wrong identity. A pin naming a missing directory never falls back to another profile: the session gets a fresh browser without the user's logins. |
| `browser.use_real_profile` | bool | `false` | persistent CDP endpoint for attaching to an existing Chromium/Chrome Consent to browse with the user's REAL logins locally: runs on a Hermes-managed SNAPSHOT of the ACTIVE default-Chromium profile (Local State -> profile.last_used; cookies, logins, prefs copied and re-synced per fresh session) driven by Hermes' packaged Chromium. The snapshot dir sidesteps Chrome 136+'s default-profile debugging block and never contends with the running browser. Turning off deletes ~/.hermes/browser-profile/ so credentials don't outlive consent. Chromium-family only; a profile that can't be copied (Firefox default, Windows browser holding its cookies) gives a fresh, signed-out browser plus a note saying why. Also gates the browser_exec `local` arg (real-profile session under a cloud backend). Desktop Settings -> Browser. |
| `browser.user_data_dir` | str | ```` | Persistent Chromium profile directory shared by local sessions; "" = a fresh throwaway profile per session. |

### `checkpoints`

| Path | Type | Default | Notes |
|---|---|---|---|
| `checkpoints` | section | `{}` | Filesystem checkpoints: snapshot the working directory once per turn (on the first write_file/patch call); restore with /rollback. Opt-in via `hermes chat --checkpoints` or enabled=True (most users never use /rollback). Single shared shadow store with real pruning. |
| `checkpoints.auto_prune` | bool | `true` | Background sweep (CLI helper thread / gateway housekeeping tick, at most once per min_interval_hours; never on the startup path — its git gc can block for tens of seconds): deletes projects whose last_touch is older than retention_days, GCs the shared store when refs moved, enforces max_total_size_mb, deletes legacy-* archives older than retention_days. It NEVER deletes orphans (workdir missing on disk) — a missing workdir may just be an unmounted volume/VPN, and an unattended sweep must not guess. Orphans: `hermes checkpoints prune` (`--keep-orphans` to skip). |
| `checkpoints.enabled` | bool | `false` | — |
| `checkpoints.max_file_size_mb` | int | `10` | Skip files larger than this (MB) when staging (datasets, model weights). 0 = no filter. |
| `checkpoints.max_snapshots` | int | `20` | Max checkpoints per working directory; enforced by ref rewrite + GC of older commits. |
| `checkpoints.max_total_size_mb` | int | `500` | Hard ceiling on total ~/.hermes/checkpoints/ size (MB); the oldest checkpoint per project is dropped round-robin until under the cap. 0 disables. |
| `checkpoints.min_interval_hours` | int | `24` | — |
| `checkpoints.retention_days` | int | `7` | — |

### `code_execution`

| Path | Type | Default | Notes |
|---|---|---|---|
| `code_execution` | section | `{}` | execute_code settings (programmatic tool calls). |
| `code_execution.kernel_idle_timeout` | int | `1800` | Session kernels are always on locally (`kernel_mode` is ignored) and remotely (tools/code_kernel_remote.py; a backend that cannot spawn a kernel fails open to per-call). One kernel per (session owner, mode, interpreter, cwd, tool-set) keeps state across calls and turns; subagents get their own. Kernels die with the session, after kernel_idle_timeout idle seconds, or by LRU eviction past max_session_kernels. A timed-out/interrupted cell kills the kernel; env is frozen at spawn (reset=true after changing passthrough). Tool RPC authority (approval, session, allow-list, call budget) is rebound per cell — that runtime boundary is the cross-cell enforcement. |
| `code_execution.max_session_kernels` | int | `4` | — |
| `code_execution.mode` | str | ``project`` | execute_code settings (programmatic tool calls). project = run in the session cwd with the active venv/conda python so project deps and relative paths resolve. strict = isolated temp dir with hermes-agent's own python (sys.executable): max isolation, project deps/relative paths won't work. Env scrubbing (*_API_KEY, *_TOKEN, *_SECRET, ...) and the tool whitelist apply in both modes. |

### `command_allowlist`

| Path | Type | Default | Notes |
|---|---|---|---|
| `command_allowlist` | list | `[]` | Permanently allowed dangerous command patterns (added via "always" approval). |

### `compression`

| Path | Type | Default | Notes |
|---|---|---|---|
| `compression` | section | `{}` | — |
| `compression.abort_on_summary_failure` | bool | `false` | When True, auto-compression whose summary fails (aux error / non-JSON / timeout) aborts instead of dropping the middle with a "summary unavailable" placeholder; the session freezes at its size until /compress (bypasses the cooldown) or /new. |
| `compression.checkpoint_required` | bool | `false` | checkpoint_required: fail closed before lossy compaction unless an active memory provider confirms checkpoint API compatibility and completes the checkpoint. |
| `compression.codex_app_server_auto` | str | ``native`` | Codex app-server thread compaction mode. The codex agent owns the thread context, so Hermes' summarizer cannot shrink it. native = codex decides; hermes = Hermes' threshold triggers thread/compact/start; off = never auto-trigger. |
| `compression.codex_gpt55_autoraise` | bool | `true` | (Historical key name.) When True, gpt-5.4/5.5/5.6 and gpt-6 Astra (any slug containing "astra" without "900k") on the ChatGPT Codex OAuth route raise their compaction trigger to 85%: Codex hard-caps them at a 272K window, so the global 50% would compact at ~136K. False = global `threshold`. Only that route; the same models via OpenAI direct, OpenRouter or another relay keep the global value. |
| `compression.codex_gpt55_autoraise_notice` | bool | `true` | Show the one-time autoraise banner; False keeps the autoraise, hides the notice. |
| `compression.codex_responses_compact_threshold` | null | `null` | Absolute server compaction trigger (input tokens). None follows the local trigger with a safety margin; explicit values only clamp downward so the server goes first. |
| `compression.codex_responses_native` | str | ``auto`` | auto: official Codex subscription only. True also opts in on other eligible Responses routes. False keeps Hermes summaries; see agent.native_compaction. |
| `compression.context_hard_ceiling_seconds` | int | `0` | Absolute cap on the *pre-commit* compress_context wait (summary/stream phase) even while tokens move. Clamped >= context_timeout_seconds when that is > 0. A started SessionDB commit is never abandoned: past the ceiling it is logged (WARNING, then ERROR) and surfaced while the host waits. context_hard_ceiling_seconds: opt-in limit prompt reading can't extend (0 = off). |
| `compression.context_timeout_seconds` | int | `120` | Inactivity budget for in-agent compress_context (loop, /compress, preflight); same progress-aware semantics as hygiene_timeout_seconds. 0 = disable the owned wrapper (callers passing commit_fence, e.g. gateway hygiene, never use it). Floored at the auxiliary compression request timeout (auxiliary.compression.timeout, min 300s): the host never judges silence before the summary request itself would time out. |
| `compression.context_total_ceiling_seconds` | int | `600` | Absolute cap on the *pre-commit* compress_context wait (summary/stream phase) even while tokens move. Clamped >= context_timeout_seconds when that is > 0. A started SessionDB commit is never abandoned: past the ceiling it is logged (WARNING, then ERROR) and surfaced while the host waits. context_hard_ceiling_seconds: opt-in limit prompt reading can't extend (0 = off). |
| `compression.enabled` | bool | `true` | — |
| `compression.hygiene_failure_cooldown_seconds` | int | `300` | skip repeated failed hygiene attempts |
| `compression.hygiene_hard_message_limit` | int | `5000` | Gateway session-hygiene force-compress threshold, by message count. |
| `compression.hygiene_max_turn_hold_seconds` | int | `10` | skip repeated failed hygiene attempts Max seconds an ARRIVING user turn is held while a streaming hygiene summary finishes; bounds user-visible latency (keep under chat idle timeouts, Telegram ~30s). On expiry the turn proceeds uncompressed; the detached worker keeps its watermark-fenced commit, so the summary is adopted at the next safe boundary. |
| `compression.hygiene_timeout_seconds` | int | `30` | Max seconds the gateway waits for pre-agent hygiene compression WITHOUT forward progress. Inactivity budget: a slow model still streaming tokens extends the wait. |
| `compression.hygiene_total_ceiling_seconds` | int | `600` | Absolute cap on the hygiene wait even while tokens are moving (bounds a trickle stream). Clamped >= hygiene_timeout_seconds. |
| `compression.idle_compact_after_seconds` | int | `0` | Opt-in idle compaction (0 = off): a session resuming after this many idle seconds compacts up front, before the first reply. Time-based complement to `threshold`; skipped when already at/below threshold × target_ratio; honors the same cooldown/anti-thrash/lock guards. Example: 1800 = 30 min. |
| `compression.in_place` | bool | `true` | in_place: compaction rewrites the message list and system prompt WITHOUT rotating the session id (no parent_session_id chain, no `name #N` renumbering), avoiding the session-rotation bug cluster. Pre-compaction turns are soft-archived under the same id (active=0, compacted=1) — still session_search-able. False = legacy rotating-compaction path. |
| `compression.max_attempts` | int | `3` | max_attempts: retry rounds before a turn gives up with "max compression attempts reached". Raise (e.g. 6) for tool-schema-heavy sessions. Validated >= 1, cap 10. |
| `compression.micro_compact` | bool | `false` | micro_compact: opt-in — after each turn fold the oldest un-absorbed exchange into a rolling summary, amortizing compression cost. Off by default because every pass rewrites sent history and breaks the prompt-cache prefix EVERY turn; enable only if the amortized stall beats the cached-prefix discount. See apps/docs/content/en/developer-guide/micro-compaction.md. |
| `compression.micro_compact_defrag_threshold_tokens` | int | `2000` | Once the rolling summary exceeds this many tokens, the next pass re-summarizes it. |
| `compression.micro_compact_every_n_turns` | int | `1` | Cadence: run a pass every Nth completed turn (1 = one cache break per turn, 5 = a fifth of the breaks). Clamped >= 1; ignored unless micro_compact is true. |
| `compression.min_tail_user_messages` | int | `1` | min_tail_user_messages: REAL (actionable) user messages guaranteed to survive in the tail. 1 = single last-user anchor; raise (e.g. 3) when bulky tool outputs fill the tail budget. |
| `compression.model_thresholds` | dict | `{}` | Per-model threshold overrides: keys substring-match the model name (longest wins), values replace the global `threshold`, e.g. {"glm-5.2": 0.40}. Prefix a key with "<provider>:" to scope it to one route ({"openai-codex:astra": 0.85} leaves Astra on OpenRouter/Nous at the global value). The <512K floor (0.75) still applies raise-only on top. |
| `compression.prepare_ahead` | bool | `true` | Write the next summary in the background near the trigger (false: write each one when compaction runs). |
| `compression.proactive_prune_min_reclaim_tokens` | int | `4096` | A prune only commits when it reclaims at least this many tokens, then waits for a trigger-sized runway to regrow before rearming. 0 = no minimum-savings gate. |
| `compression.proactive_prune_min_result_chars` | int | `8000` | Prune's summarize pass only touches tool results larger than this (chars); clamped >= 200 so a generated summary can't be re-summarized. |
| `compression.proactive_prune_tokens` | int | `0` | proactive_prune_tokens: opt-in trigger (tokens) for the deterministic no-LLM tool-result prune, independent of `threshold` (which rarely fires on large windows, so old tool output is re-sent every turn); e.g. 48000 reclaims early. 0 = off. Tail protected by `protect_last_n`. Built-in compressor only. Each committed prune rewrites sent history and breaks the prompt-cache prefix — the min_reclaim gate below keeps those breaks episodic. |
| `compression.progress_notices` | bool | `false` | progress_notices: when True, routine compression progress statuses (compacting/ preflight/pre-API/idle/retry) reach chat gateways instead of being filtered as noise. Failure notices and manual /compress feedback are always visible. |
| `compression.protect_first_n` | int | `3` | Non-system head messages always kept verbatim, in ADDITION to the (always protected) system prompt. 0 = pin nothing but system prompt + summary + tail. |
| `compression.protect_last_n` | int | `20` | protect_last_n: minimum recent messages kept uncompressed, honoured up to a small count floor; the verbatim tail is otherwise token-bounded and never above 20% of the window. |
| `compression.tail_mode` | str | ``lean`` | "progress_notices": False, # opt-in (#52995): when True, routine compression fraction of threshold to preserve as recent tail tail_mode: "lean" = clamped 2.5%-of-window tail (10K floor / 25K cap) plus chunked digests, anchor index, verbatim user messages and session_search pointers in the summary (~3x fewer retained tokens; a few extra summarizer calls at the boundary). "legacy" = 0.20×threshold verbatim tail (100-240K tokens on big windows). |
| `compression.target_ratio` | float | `0.2` | "progress_notices": False, # opt-in (#52995): when True, routine compression fraction of threshold to preserve as recent tail |
| `compression.threshold` | float | `0.5` | threshold: compress when context usage exceeds this ratio. Models with windows below 512K are floored at 0.75 (raise-only) so compaction doesn't fire with half the window free; set above 0.75 to override the floor. |
| `compression.threshold_tokens` | null | `null` | threshold_tokens: optional absolute token cap — when set, compression triggers at the lower of the ratio threshold and this count. Clamped to the model's context length. Off by default: no single count suits windows from 64K to 1M+, so the ratio decides. |

### `computer_use`

| Path | Type | Default | Notes |
|---|---|---|---|
| `computer_use` | section | `{}` | — |
| `computer_use.allow_unsigned_driver` | bool | `false` | macOS only: allow an UNSIGNED CuaDriver.app for the private-session daemon. False fails closed unless signed with the official com.trycua.driver identity. Only for local driver development from source. |
| `computer_use.autostart` | bool | `false` | Windows only: opt IN to the per-boot cua-driver-serve logon task. False (default) keeps the driver on-demand — Computer Use starts it per session, exactly as on macOS/Linux, and install/enable flows register no scheduled task (#97389). True registers (or repairs) the task at install time — needed to drive Windows over SSH, where Session 0 has no interactive desktop (see the computer-use guide). |
| `computer_use.ax_max_elements` | int | `200` | Bound cua-driver's accessibility-tree WALK on every capture (get_window_state max_elements). _DEFAULT_MAX_ELEMENTS in tools/computer_use/tool.py caps the SURFACED element list at 100 and spills the rest to a cache file, so an unbounded walk pays for nodes the model never sees: measured on macOS (cua-driver 0.28.2, M-series) a 1,444-node Chrome window went 540 ms -> 83 ms and a 456-node Finder window 6.9 s -> 0.6 s at 200, with the returned elements a prefix of the unbounded walk. 0 omits max_elements: driver default (250 nodes on Cua >= 0.35), not unlimited. ~400 keeps the full first 100 visible elements on a pathological tree, at ~1.4 s on Finder; the walk's cost grows with the bound, so keep it in the low hundreds. This caps the nodes COLLECTED, not the walk's wall clock: a target whose AX surface exceeds the driver's own 20 s walk timeout still fails at every bound (measured; a depth bound does not help there either). |
| `computer_use.capability_manifest` | str | ```` | Path (~ ok) to the reviewed manifest for permission_mode bounded; passed as --capability-manifest. See cua.ai/docs/reference/cua-driver/permission-modes |
| `computer_use.capture_after_mode` | str | ``som`` | capture_after mode: som = screenshot + overlays; ax = elements only, no PNG (faster); vision = pixels only. |
| `computer_use.cua_telemetry` | bool | `false` | cua-driver's upstream PostHog telemetry defaults ON; Hermes sets CUA_DRIVER_RS_TELEMETRY_ENABLED=0 in every child env unless this is true. |
| `computer_use.max_image_dimension` | int | `1456` | Cap driver screenshot longest edge (pixels) via set_config at session start; shrinks SOM multimodal payloads. 0 disables. |
| `computer_use.native_wayland` | bool | `false` | — |
| `computer_use.no_overlay` | null | `null` | Disable cua-driver's cursor overlay, which can peg a core when idle (macOS redraw loop; Linux/WSL2 idle spin). None = auto (off on macOS + headless/ WSL2 Linux, on elsewhere); True = always disable; False = always enable. The overlay shows where agent actions land but can peg a core when idle (macOS vImage redraw loop #47032; Linux/WSL2 idle spin #28152). cua-driver ≥ 0.6.x supports --no-overlay; Hermes also calls set_agent_cursor_enabled(false) after start_session when this is on. |
| `computer_use.permission_mode` | str | ``standard`` | standard = cua-driver's own approval boundary; bounded = no runtime prompts, anything outside capability_manifest fails closed. `unrestricted` is NOT accepted here: it stays on the per-session YOLO toggle so config can't bypass approvals. |

### `context`

| Path | Type | Default | Notes |
|---|---|---|---|
| `context` | section | `{}` | Context engine — how the context window is managed near the token limit. "compressor" = built-in lossy summarization; or a plugin name (e.g. "lcm") installed in plugins/context_engine/<name>/ or ~/.hermes/plugins/. |
| `context.engine` | str | ``compressor`` | — |
| `context.memory_trim` | section | `{}` | Return freed glibc pages at agent/TUI cleanup boundaries (no-op elsewhere). |
| `context.memory_trim.cooldown_seconds` | float | `60.0` | — |
| `context.memory_trim.enabled` | bool | `true` | — |
| `context.memory_trim.info_log_min_delta_mb` | float | `0.0` | INFO-log every Nth periodic trim; force paths always log. Suppress INFO logs when the readable RSS delta is smaller; 0 = log all. |
| `context.memory_trim.log_every_n` | int | `1` | INFO-log every Nth periodic trim; force paths always log. |

### `context_file_max_chars`

| Path | Type | Default | Notes |
|---|---|---|---|
| `context_file_max_chars` | null | `null` | Hard cap (chars) for one auto-loaded context file (SOUL.md, AGENTS.md, CLAUDE.md, .hermes.md, .cursorrules) before head/tail truncation. null = scale with the model's context window (floor 20K, ceiling 500K); a positive int pins a fixed cap. Separate from read_file limits. |

### `context_file_read_timeout`

| Path | Type | Default | Notes |
|---|---|---|---|
| `context_file_read_timeout` | float | `5.0` | Seconds to wait for a single context file read before skipping it with a warning. Guards startup against network-backed filesystems (iCloud Drive, OneDrive, NFS) that can block a cold read. |

### `credential_pool_strategies`

| Path | Type | Default | Notes |
|---|---|---|---|
| `credential_pool_strategies` | dict | `{}` | — |

### `cron`

| Path | Type | Default | Notes |
|---|---|---|---|
| `cron` | section | `{}` | — |
| `cron.allow_agent_scheduling` | bool | `false` | False skips recurring misses beyond the local grace window. Let cron-spawned agents use the cronjob toolset (the "cron-librarian" pattern). Off by default: policy-denied in cron context to prevent unattended scheduling loops. Jobs created this way are user-owned in the same flat jobs table. Interactive toolsets (messaging/clarify) stay denied in cron regardless. |
| `cron.catch_up_missed` | bool | `true` | False skips recurring misses beyond the local grace window. |
| `cron.chronos` | section | `{}` | Chronos settings; consulted only when provider == "chronos". All non-secret — the agent holds NO scheduler credentials (provision reuses the Nous Portal token). |
| `cron.chronos.callback_url` | str | ```` | This agent's publicly reachable base URL; NAS POSTs {callback_url}/api/cron/fire. "" -> Chronos unavailable, resolver falls back to the built-in ticker. |
| `cron.chronos.expected_audience` | str | ```` | Expected JWT audience (e.g. "agent:{instance_id}"). |
| `cron.chronos.nas_jwks_url` | str | ```` | Expected JWT audience (e.g. "agent:{instance_id}"). NAS JWKS URL for verifying the fire JWT signature. "" -> the fire endpoint refuses all tokens (never an unsigned decode). |
| `cron.chronos.portal_url` | str | ``https://portal.nousresearch.com`` | NAS/portal base URL that arms/cancels one-shots and mints the inbound fire JWT (used as the expected issuer). |
| `cron.delivery` | section | `{}` | Delivery behaviour for cron output sent through a live gateway adapter. |
| `cron.delivery.notify` | bool | `true` | Delivery behaviour for cron output sent through a live gateway adapter. Mark cron deliveries FINAL so the platform pushes them (Telegram's "important" mode otherwise sends with disable_notification=True and briefs look undelivered). False = silent, no-push deliveries. |
| `cron.failure_repeat_alert_hours` | int | `6` | A job failing with the SAME error alerts once, then stays silent for this many hours before one reminder ping (the run is still recorded; `hermes cron incidents` shows it). A green run or a different error alerts again immediately; `hermes cron incidents ack` silences a signature for good. 0 = re-alert on every failing run. Keep in sync with cron.scheduler.DEFAULT_FAILURE_REPEAT_ALERT_HOURS. |
| `cron.max_parallel_jobs` | null | `null` | Max due jobs run in parallel per tick. None/0 = unbounded (thread count only); 1 = serial. Env override: HERMES_CRON_MAX_PARALLEL. |
| `cron.media_send_timeout_seconds` | int | `300` | Timeout (seconds) per media attachment send during gateway delivery; large attachments (long TTS audio, big exports) need more than 30s. Env: HERMES_CRON_MEDIA_SEND_TIMEOUT. Keep in sync with cron.scheduler._DEFAULT_MEDIA_SEND_TIMEOUT. |
| `cron.mirror_delivery` | bool | `false` | Make cron deliveries CONTINUABLE (user can reply to a brief with it in context). False keeps deliveries isolated to the job's session; per-job `attach_to_session` overrides. Thread-capable platforms (Telegram topics, Discord/Slack threads) get a seeded thread per job via create_handoff_thread; DM-only platforms mirror the brief into the target DM session. Appended at a turn boundary via mirror_to_session, cached system prompt untouched. User-written bare platforms address home conversations, unlike `all` broadcast expansions, which do not gain mirror eligibility. |
| `cron.model` | str | ```` | Default model for cron jobs (WHAT model runs). Fire-time resolution: per-job pin > cron.model > model.default (the main agent model). An unpinned job follows the main model on every run; cron.model decouples the whole fleet from chat. "" = fall through. |
| `cron.model_provider` | str | ```` | Inference provider paired with cron.model (NOT the scheduler provider below). "" = resolve from global config. |
| `cron.output_retention` | int | `50` | save_job_output keeps the N most recent .md files per job; 0 or negative disables pruning (for externally managed cleanup). |
| `cron.preflight` | bool | `true` | Pre-dispatch validation: before building any agent machinery, verify the provider API key resolves (unless a fallback chain exists), attached skills are ready, and delivery platforms are configured. Failure -> last_status=blocked_config, ONE alert, no LLM call. False = fail during the run instead. |
| `cron.provider` | str | ```` | Cron SCHEDULER provider (WHEN a due job fires). "" = built-in in-process 60s ticker. Name an installed provider (plugins/cron_providers/<name>/ or $HERMES_HOME/plugins/ <name>/), e.g. "chronos" (NAS-mediated managed cron for scale-to-zero). An unknown or unavailable provider falls back to the built-in so cron never loses its trigger. |
| `cron.require_restart_safe_scope` | bool | `false` | Managed systemd gateway with no user session (containers, no linger): false runs cron jobs as a direct external subprocess (warns once; no cgroup isolation), true fails closed with the enable-linger remedy. Kanban always requires a scope. |
| `cron.script_timeout_seconds` | int | `3600` | Timeout (seconds) for a no-agent cron script. Env: HERMES_CRON_SCRIPT_TIMEOUT. Keep in sync with cron.scheduler._DEFAULT_SCRIPT_TIMEOUT. |
| `cron.session_db_timeout_seconds` | int | `10` | Timeout (seconds) for SessionDB() init inside cron jobs: state.db open/migrate has no timeout of its own against a wedged sqlite3.connect, and an unbounded hang wedges the job's dispatch guard forever. Env: HERMES_CRON_SESSION_DB_TIMEOUT. 0 = unlimited. |
| `cron.wrap_response` | bool | `true` | Wrap delivered cron responses with a task-name header and "The agent cannot see this message" footer. False = clean output. |

### `curator`

| Path | Type | Default | Notes |
|---|---|---|---|
| `curator` | section | `{}` | Curator — background maintenance of AGENT-CREATED skills (never hub-installed): marks long-unused skills stale, archives (never deletes) obsolete ones, optionally consolidates overlaps via a forked aux-model agent. Inactivity-triggered from session start, no cron daemon. `hermes curator status` shows the last run. |
| `curator.archive_after_days` | int | `30` | hours between runs only run after the agent has been idle this long mark "stale" after this many unused days move to skills/.archive/ (recoverable) after this many |
| `curator.archive_ttl_days` | int | `0` | TTL purge of skills/.archive/: 0 = never; > 0 lets the explicit `hermes curator purge` delete older archived skills (never automatic; logged in the ledger). |
| `curator.backup` | section | `{}` | Before a consolidation pass (the only one that rewrites skill content in place), snapshot ~/.hermes/skills/ to ~/.hermes/skills/.curator_backups/<utc-iso>/skills.tar.gz (`hermes curator rollback`). The prune-only pass just moves directories into .archive/ and takes none. |
| `curator.backup.enabled` | bool | `true` | — |
| `curator.backup.keep` | int | `2` | retain last N regular snapshots |
| `curator.consolidate` | bool | `false` | hours between runs only run after the agent has been idle this long mark "stale" after this many unused days move to skills/.archive/ (recoverable) after this many LLM consolidation (umbrella-building) pass. OFF = deterministic inactivity prune only, no aux-model cost. `hermes curator run --consolidate` overrides once. |
| `curator.enabled` | bool | `true` | — |
| `curator.interval_hours` | int | `168` | hours between runs |
| `curator.min_idle_hours` | int | `2` | hours between runs only run after the agent has been idle this long |
| `curator.prune_builtins` | bool | `false` | Also prune bundled built-ins (a suppression list stops `hermes update` restoring them); hub-installed skills are NEVER pruned. OFF by default: shipped skills vanishing from `skills_list` because nobody loaded them for 30 days surprised people (57 gone in one startup tick). true = built-ins age out like agent-created skills. |
| `curator.stale_after_days` | int | `14` | hours between runs only run after the agent has been idle this long mark "stale" after this many unused days |

### `dashboard`

| Path | Type | Default | Notes |
|---|---|---|---|
| `dashboard` | section | `{}` | gateway/webapp_listener.py |
| `dashboard.basic_auth` | section | `{}` | Username/password gate (dashboard_auth/basic plugin, no OAuth IDP). Active when username plus password_hash (preferred) or password (hashed in-memory) are set; empty username = no-op. Env HERMES_DASHBOARD_BASIC_AUTH_USERNAME / _PASSWORD_HASH / _PASSWORD / _SECRET / _TTL_SECONDS win when non-empty. secret signs session tokens; empty = random per-process key (sessions die on restart, no multi-worker) — set 32+ random bytes. Hash: plugins.dashboard_auth.basic.hash_password('PW'). |
| `dashboard.basic_auth.password` | str | ```` | scrypt$... |
| `dashboard.basic_auth.password_hash` | str | ```` | scrypt$... |
| `dashboard.basic_auth.secret` | str | ```` | — |
| `dashboard.basic_auth.session_ttl_seconds` | int | `0` | 0 → plugin default (12h) |
| `dashboard.basic_auth.username` | str | ```` | — |
| `dashboard.compute_host_heartbeat_secs` | int | `15` | — |
| `dashboard.compute_host_respawn_max` | int | `3` | — |
| `dashboard.drain_auth` | section | `{}` | session_token plugin: a provisioned HERMES_DASHBOARD_SESSION_TOKEN (literal or file:<path>) authorizes the gated dashboard; enabled: false opts out Drain-control token auth (dashboard_auth/drain plugin): the secret is NOT here (env HERMES_DASHBOARD_DRAIN_SECRET); no-op unless >=256-bit, weak secrets rejected (fail-closed). |
| `dashboard.drain_auth.min_secret_chars` | int | `43` | session_token plugin: a provisioned HERMES_DASHBOARD_SESSION_TOKEN (literal or file:<path>) authorizes the gated dashboard; enabled: false opts out Drain-control token auth (dashboard_auth/drain plugin): the secret is NOT here (env HERMES_DASHBOARD_DRAIN_SECRET); no-op unless >=256-bit, weak secrets rejected (fail-closed). |
| `dashboard.drain_auth.scope` | str | ``drain`` | session_token plugin: a provisioned HERMES_DASHBOARD_SESSION_TOKEN (literal or file:<path>) authorizes the gated dashboard; enabled: false opts out Drain-control token auth (dashboard_auth/drain plugin): the secret is NOT here (env HERMES_DASHBOARD_DRAIN_SECRET); no-op unless >=256-bit, weak secrets rejected (fail-closed). |
| `dashboard.oauth` | section | `{}` | OAuth gate (engaged when --host is set and --insecure is not), read by the Nous Portal plugin. Env HERMES_DASHBOARD_OAUTH_CLIENT_ID / HERMES_DASHBOARD_PORTAL_URL win when non-empty. Empty client_id = no provider; empty portal_url = production. |
| `dashboard.oauth.client_id` | str | ```` | agent:{instance_id} — Portal provisions this |
| `dashboard.oauth.portal_url` | str | ```` | agent:{instance_id} — Portal provisions this |
| `dashboard.public_url` | str | ```` | Public URL (env HERMES_DASHBOARD_PUBLIC_URL): full authority (scheme + host + optional prefix, e.g. https://example.com/hermes) for the OAuth redirect_uri; its hostname is trusted by Host/Origin guards and engages the auth gate when non-loopback. For proxies that don't forward X-Forwarded-Host/-Proto/-Prefix; X-Forwarded-Prefix is then IGNORED on the OAuth path. Empty or malformed (no http(s):// + host, or quote/angle/whitespace chars) = reconstruct from headers. |
| `dashboard.session_token_auth` | section | `{}` | session_token plugin: a provisioned HERMES_DASHBOARD_SESSION_TOKEN (literal or file:<path>) authorizes the gated dashboard; enabled: false opts out |
| `dashboard.session_token_auth.enabled` | bool | `true` | session_token plugin: a provisioned HERMES_DASHBOARD_SESSION_TOKEN (literal or file:<path>) authorizes the gated dashboard; enabled: false opts out |
| `dashboard.show_token_analytics` | bool | `false` | Token/cost analytics surfaces are hidden by default: the numbers are a local LOWER-BOUND estimate, not billing — only successful main-agent responses with a response.usage count; auxiliary calls, retries, fallbacks and cache writes are missed, so the total can be 10x-100x under the provider bill. |
| `dashboard.startup_orphan_sweep` | bool | `true` | On gateway boot, close tui/desktop/subagent rows orphaned by a dead gateway (start AND newest message older than HERMES_TUI_SESSION_TTL_S, default 6h) with end_reason='startup_orphan_reap'; otherwise they stay phantom "active" forever. Messaging-gateway and live sessions are never touched; swept rows stay resumable. The ws-orphan grace timer above is in-process, so a gateway restart (update, crash, systemd) leaves disconnected sessions ``ended_at IS NULL`` forever — phantom "active" rows in /resume and dashboards. See #65194. |
| `dashboard.theme` | str | ``default`` | Visual theme: "default" \| "midnight" \| "ember" \| "mono" \| "cyberpunk" \| "rose" |
| `dashboard.trusted_proxies` | list | `[]` | IPs / bounded CIDRs of reverse proxies trusted to supply X-Forwarded-Proto/-For. Loopback always trusted; wildcards and /0 rejected (spoofing guard). |
| `dashboard.turn_isolation` | bool | `false` | Process-isolation rollout controls. Read via the raw config loader, so tui_gateway.server also owns explicit defaults. |
| `dashboard.ws_orphan_activity_stale_s` | float | `600.0` | A detached RUNNING turn is only interrupted once its activity clock (API waits, stream tokens, tool heartbeats) has been idle this many seconds; an active turn runs to completion. Default = agent.turn_liveness.timeout_s. 0 = interrupt at grace. See #100325, #98028. |
| `dashboard.ws_orphan_reap_grace_s` | float | `20.0` | Grace (seconds) before a WS-orphaned gateway session is interrupted/reaped after its client disconnects. 0 = park forever. Env: HERMES_TUI_WS_ORPHAN_REAP_GRACE_S. |
| `dashboard.ws_ping_interval` | float | `20.0` | WS keepalive (s), NON-loopback binds only (loopback never pings); fail after TWO missed pongs under the ~100 s tunnel cap (web_server_keepalive). Remote: 60/40. null or 0 = pings off. |
| `dashboard.ws_ping_timeout` | float | `20.0` | — |

### `database`

| Path | Type | Default | Notes |
|---|---|---|---|
| `database` | section | `{}` | journal_mode: SQLite journal mode for every Hermes DB. "wal" default; use "delete" on weak-fsync/shared filesystems where WAL is not crash-safe (macOS virtiofs, NFS, SMB). |
| `database.journal_mode` | str | ``wal`` | — |
| `database.journal_size_limit` | null | `null` | — |
| `database.wal_autocheckpoint` | null | `null` | — |

### `delegation`

| Path | Type | Default | Notes |
|---|---|---|---|
| `delegation` | section | `{}` | Subagent delegation: `backend` = task-routing strategy ("default": keys below), `backends.<name>` = its settings. |
| `delegation.api_key` | str | ```` | direct OpenAI-compatible endpoint for subagents key for delegation.base_url (empty = the parent's key, or the named provider's own) |
| `delegation.api_mode` | str | ```` | direct OpenAI-compatible endpoint for subagents key for delegation.base_url (empty = the parent's key, or the named provider's own) Wire protocol for delegation.base_url: "chat_completions" \| "codex_responses" \| "anthropic_messages". Empty = auto-detect from URL (e.g. /anthropic suffix); set explicitly for non-standard endpoints. |
| `delegation.auto_resume` | bool | `false` | — |
| `delegation.auto_resume_deadline_minutes` | int | `360` | — |
| `delegation.backend` | str | ``default`` | — |
| `delegation.backends` | dict | `{}` | — |
| `delegation.base_url` | str | ```` | direct OpenAI-compatible endpoint for subagents |
| `delegation.child_timeout_seconds` | int | `0` | Inactivity cap per child (seconds, floor 30) — time with NO progress, not total runtime. 0 = no cap: children fail only from real errors (API, tools, iteration budget). A progressing child (including one waiting on a multi-minute completion) restarts the window; a frozen one is caught. |
| `delegation.compression_threshold_tokens` | int | `0` | compression_threshold_tokens: optional absolute cap on a subagent's compaction TRIGGER (not the request payload), applied as the lower of this and the child's ratio threshold. 0 (default) = no subagent-specific cap; children compact where the parent does — the lower of 0.50 x window and the global compression.threshold_tokens cap. A replay of a 1,393-agent run showed 200K-400K caps within 5% of each other in cost once cache prefixes are intact, and every compaction is a chance to lose detail, so the default stays off. A token count >= 16000 enables it; other values (true, "200k") are config errors: warned and ignored. |
| `delegation.fallback_providers` | null | `null` | e.g. "google/gemini-3-flash-preview" (empty = inherit parent) e.g. "openrouter" (empty = inherit parent provider + credentials) Fallback chain for delegated children (same entry format as the top-level list). For an unpinned child, null = inherit the parent chain; [] = disable fallback. A child pinned by provider, endpoint, or model gets no fallback unless this setting declares one explicitly. |
| `delegation.gateway_mode` | str | ``auto`` | gateway: inline (join in the turn) \| background \| auto = inline where interim msgs are off |
| `delegation.independent_completions` | bool | `false` | max s siblings wait for the 1st child's 1st chunk (not a stagger); 0 = off Background fan-outs return as ONE message when the whole call finishes. true = each task (or `group`) returns on its own as it finishes — more new turns for the orchestrator. |
| `delegation.inherit_mcp_toolsets` | bool | `true` | Narrowed child toolsets keep the parent's MCP toolsets (toolsets=["web"] keeps MCP); false = strict |
| `delegation.max_concurrent_children` | int | `10` | Max parallel children per batch AND concurrent background units (async beyond it runs sync). Floor 1. |
| `delegation.max_iterations` | null | `null` | Per-child iteration cap, parsed like agent.max_turns: None = unlimited (250 truncated work), int caps. |
| `delegation.max_resumable` | int | `32` | — |
| `delegation.max_spawn_depth` | int | `1` | gateway: inline (join in the turn) \| background \| auto = inline where interim msgs are off Orchestrator role controls. Depth floored at 1, no ceiling; each level multiplies cost. 1 = flat, 2 = orchestrator→leaf, 3+ = deeper |
| `delegation.max_summary_chars` | int | `24000` | Hard per-summary char ceiling on subagent results, layered on the dynamic budget (each summary is sized to the parent's remaining context headroom; trimmed text spills to ~/.hermes/cache/delegation/ with a head+tail window + read_file offset footer, nothing lost). 0 disables the ceiling; the dynamic budget still applies. |
| `delegation.model` | str | ```` | e.g. "google/gemini-3-flash-preview" (empty = inherit parent) |
| `delegation.oneshot_max_children` | int | `2` | gateway: inline (join in the turn) \| background \| auto = inline where interim msgs are off Orchestrator role controls. Depth floored at 1, no ceiling; each level multiplies cost. 1 = flat, 2 = orchestrator→leaf, 3+ = deeper false = every child is a leaf, whatever max_spawn_depth says Total subagents a finite one-shot run (hermes chat -q / --oneshot) may spawn; 0 = unlimited. Each child re-pays a cold system prompt and re-explores the repo, and one-shot spawns are mostly "review my own work" rather than parallel work (agent/oneshot_footprint.py). |
| `delegation.orchestrator_enabled` | bool | `true` | gateway: inline (join in the turn) \| background \| auto = inline where interim msgs are off Orchestrator role controls. Depth floored at 1, no ceiling; each level multiplies cost. 1 = flat, 2 = orchestrator→leaf, 3+ = deeper false = every child is a leaf, whatever max_spawn_depth says |
| `delegation.prefix_stagger_seconds` | int | `0` | max s siblings wait for the 1st child's 1st chunk (not a stagger); 0 = off |
| `delegation.provider` | str | ```` | e.g. "google/gemini-3-flash-preview" (empty = inherit parent) e.g. "openrouter" (empty = inherit parent provider + credentials) |
| `delegation.reasoning_effort` | str | ```` | Subagent effort: "ultra" \| "max" \| "xhigh" \| "high" \| "medium" \| "low" \| "minimal" \| "none" (empty = inherit) |
| `delegation.request_overrides` | dict | `{}` | Per-child request settings on every delegation call (all resolution branches). Top-level keys = API kwargs (e.g. service_tier); "extra_body" sub-dict merges into extra_body, e.g. {"extra_body": {"provider": {"sort": "throughput"}}}. Explicit values win OVER runtime/parent overrides (extra_body deep-merged 1 level). |
| `delegation.resumable_ttl_hours` | int | `48` | — |
| `delegation.subagent_auto_approve` | bool | `false` | Subagent threads ALWAYS resolve approvals non-interactively (the parent TUI owns stdin; input() from a worker would deadlock). false = auto-deny, true = auto-approve "once"; both log a warning audit line. true only for trusted batch work. |
| `delegation.surface_child_process_notifications` | bool | `false` | Subagent background processes (task_id "sa-...") route notify_on_complete / watch_pattern notifications to the PARENT; false suppresses them (the child's result is the deliverable). Async-delegation results are NEVER suppressed. auto_resume: opt-in (spends tokens unattended), gives up with one failure after the deadline. |

### `desktop`

| Path | Type | Default | Notes |
|---|---|---|---|
| `desktop` | section | `{}` | Hermes Desktop (Electron) launch options; only affect `hermes desktop`. |
| `desktop.auto_continue` | section | `{}` | Auto-continue a turn killed by a crash: resuming re-submits the interrupted prompt if fresh; a stale one just shows the recovered partial transcript. |
| `desktop.auto_continue.enabled` | bool | `true` | — |
| `desktop.auto_continue.freshness_minutes` | int | `15` | How recent the interruption must be to auto-continue (minutes). |
| `desktop.auto_continue.max_attempts` | int | `2` | Crash-loop breaker: max automatic re-runs of one interrupted turn. |
| `desktop.disable_gpu` | str | ``auto`` | Bridged to HERMES_DESKTOP_DISABLE_GPU: auto = disable GPU only on remote displays (SSH/VNC/RDP); true = always software rendering (no-GPU VMs where the GPU path hangs); false = always keep GPU on. |
| `desktop.electron_flags` | list | `[]` | Extra Electron flags per launch, e.g. ["--ozone-platform=x11"] or GPU workarounds. List of strings; a single string is shell-split. |
| `desktop.font_family` | str | ```` | Hermes Desktop (Electron) launch options; only affect `hermes desktop`. CSS font-family for the app's chat and UI text (e.g. "OpenDyslexic"). Layered in front of the active theme's own sans stack so missing glyphs still fall through. Empty = the theme's face. The terminal pane is terminal.font_family. |
| `desktop.macos_signing_identity` | str | ```` | macOS only: code-signing identity (login-keychain cert; self-signed works) to re-sign locally rebuilt apps so the Designated Requirement — and thus TCC grants — survives updates. Empty = default ad-hoc identifier-pinned signing. |
| `desktop.manage_launcher_entry` | bool | `true` | Linux: False preserves an existing custom XDG launcher entry; missing entries are still created. True keeps the generated entry current on each launch. |
| `desktop.ozone_platform_hint` | str | ``auto`` | Linux Ozone backend, bridged to ELECTRON_OZONE_PLATFORM_HINT (explicit env wins). auto = Chromium default; x11 = XWayland, for compositors that ignore always-on-top for Wayland clients (e.g. COSMIC) — also puts the HUD on the solid-window input path; wayland = force a native Wayland surface. See #84011. |
| `desktop.password_store` | str | ``auto`` | Linux keychain for token storage (Chromium --password-store). auto = detect KWallet (KDE env) or any org.freedesktop.secrets provider via D-Bus; gnome-libsecret\|kwallet\|kwallet5\|kwallet6\|basic force one (basic = unencrypted). Bridged to HERMES_DESKTOP_PASSWORD_STORE; ignored off-Linux. |
| `desktop.renderer_accessibility` | bool | `true` | Expose the renderer's accessibility tree to the OS (macOS/Windows) so dictation/IME tools that insert text via the accessibility APIs can reach the composer (#118271, #92607). False bridges to HERMES_DESKTOP_RENDERER_ACCESSIBILITY=0 and skips the tree (perf opt-out). |
| `desktop.renderer_max_old_space_mb` | int | `0` | V8 old-space ceiling (MB) for the renderer, applied as --js-flags=--max-old-space-size=N by the app itself (also for Start-menu / .desktop launches). 0 = Chromium's default limit. A ceiling turns a machine-wide freeze into a bounded renderer reload (#77311). |
| `desktop.repo_scan_enabled` | bool | `true` | Git repo discovery for the Projects sidebar. Empty roots are a safe no-op; users must explicitly configure roots for filesystem scanning. Session-derived projects remain available. |
| `desktop.repo_scan_exclude_paths` | list | `[]` | — |
| `desktop.repo_scan_roots` | list | `[]` | — |
| `desktop.ssh_path` | str | ```` | Windows only: explicit ssh client for SSH connections, the -G config probe and SSH terminals, e.g. "C:\\Program Files\\Git\\usr\\bin\\ssh.exe" when the in-box OpenSSH is missing or broken. Empty = System32 OpenSSH, then Git for Windows' ssh.exe, then PATH. Read by the app before its first window; restart to apply. Ignored off-Windows. |

### `discord`

| Path | Type | Default | Notes |
|---|---|---|---|
| `discord` | section | `{}` | — |
| `discord.allow_any_attachment` | bool | `false` | DEPRECATED no-op (uploads are always cached; messaging auth is the gate). Kept so existing configs don't error. Env: DISCORD_ALLOW_ANY_ATTACHMENT. |
| `discord.allowed_channels` | str | ```` | require @mention to respond in server channels comma-separated channel IDs answered without mention if set, ONLY respond in these channel IDs (whitelist) |
| `discord.approval_mentions` | bool | `false` | Mention allowed users on approval prompts so owners notice them in shared channels. Env: DISCORD_APPROVAL_MENTIONS. |
| `discord.auto_thread` | bool | `true` | require @mention to respond in server channels comma-separated channel IDs answered without mention if set, ONLY respond in these channel IDs (whitelist) auto-create threads on @mention in channels (like Slack) |
| `discord.bots_require_inline_mention` | bool | `true` | require @mention in threads too (multi-bot threads) Bot authors must type @thisbot to trigger a reply; Discord reply pings alone do not count. Set False only for trusted legacy relays. Humans are unaffected. |
| `discord.channel_prompts` | dict | `{}` | per-channel ephemeral system prompts (forum parents apply to child threads) |
| `discord.dm_role_auth_guild` | str | ```` | Opt-in DM role auth: DISCORD_ALLOWED_ROLES normally authorizes guild messages only (DMs need DISCORD_ALLOWED_USERS). A guild ID here also authorizes DMs from that guild's members holding the allowed role. Unset / "" / 0 = off. See #12136. |
| `discord.free_response_auto_thread` | bool | `false` | require @mention to respond in server channels comma-separated channel IDs answered without mention if set, ONLY respond in these channel IDs (whitelist) auto-create threads on @mention in channels (like Slack) Free-response channels reply inline by default; true also gives each top-level message in them its own thread (still mention-free). Env: DISCORD_FREE_RESPONSE_AUTO_THREAD. |
| `discord.free_response_channels` | str | ```` | require @mention to respond in server channels comma-separated channel IDs answered without mention |
| `discord.history_backfill` | bool | `true` | Prepend recent channel scrollback when triggered (recovers messages gated out by require_mention); limit = max messages scanned. |
| `discord.history_backfill_limit` | int | `50` | — |
| `discord.max_attachment_bytes` | int | `33554432` | Max bytes per cached attachment (held in memory while written); 0 = no cap. Env: DISCORD_MAX_ATTACHMENT_BYTES. |
| `discord.missed_message_backfill` | section | `{}` | Replay messages missed while offline, after reconnect/startup. |
| `discord.missed_message_backfill.channels` | str | ```` | comma-separated channel IDs; empty uses free_response_channels |
| `discord.missed_message_backfill.enabled` | bool | `false` | — |
| `discord.missed_message_backfill.limit` | int | `100` | comma-separated channel IDs; empty uses free_response_channels only inspect messages from the last 6 hours global cap on messages scanned per reconnect |
| `discord.missed_message_backfill.max_attempts` | int | `3` | comma-separated channel IDs; empty uses free_response_channels only inspect messages from the last 6 hours global cap on messages scanned per reconnect cap on recovered messages dispatched per reconnect lifetime re-dispatch cap for one message, whatever its outcome |
| `discord.missed_message_backfill.max_dispatches` | int | `10` | comma-separated channel IDs; empty uses free_response_channels only inspect messages from the last 6 hours global cap on messages scanned per reconnect cap on recovered messages dispatched per reconnect |
| `discord.missed_message_backfill.window_seconds` | int | `21600` | comma-separated channel IDs; empty uses free_response_channels only inspect messages from the last 6 hours |
| `discord.reactions` | bool | `true` | add 👀/✅/❌ reactions to messages during processing |
| `discord.require_mention` | bool | `true` | require @mention to respond in server channels |
| `discord.server_actions` | str | ```` | discord / discord_admin tools: allowed actions (comma string or YAML list; empty = all, subject to bot intents; unknown names dropped with a warning): list_guilds, server_info, list_channels, channel_info, list_roles, member_info, search_members, fetch_messages, list_pins, pin_message, unpin_message, create_thread, add_role, remove_role. |
| `discord.thread_require_mention` | bool | `false` | require @mention in threads too (multi-bot threads) |
| `discord.voice_channel_inactivity_timeout_seconds` | int | `300` | Voice-channel inactivity timeout (seconds); 0 = stay until `/voice leave`. |
| `discord.voice_fx` | section | `{}` | Voice-channel software mixer (plugins/platforms/discord/voice_mixer.py): ambient "thinking" bed, verbal acks and TTS OVERLAP (ambient ducked) vs stop-and-swap. |
| `discord.voice_fx.ack_enabled` | bool | `true` | master switch for the mixer subsystem play the idle "thinking" bed while tools run custom loop audio file; "" = synthesised pad idle bed loudness, 0.0–1.0 ambient loudness while speech plays TTS / ack loudness, 0.0–1.0 speak a short phrase before the first tool call |
| `discord.voice_fx.ack_phrases` | list | `[`Let me look into that.`, `One moment.`, `Checking on that now.`, `Give me a sec.`, `O...` | master switch for the mixer subsystem play the idle "thinking" bed while tools run custom loop audio file; "" = synthesised pad idle bed loudness, 0.0–1.0 ambient loudness while speech plays TTS / ack loudness, 0.0–1.0 speak a short phrase before the first tool call picked at random; [] disables phrases |
| `discord.voice_fx.ambient_enabled` | bool | `true` | master switch for the mixer subsystem play the idle "thinking" bed while tools run |
| `discord.voice_fx.ambient_gain` | float | `0.18` | master switch for the mixer subsystem play the idle "thinking" bed while tools run custom loop audio file; "" = synthesised pad idle bed loudness, 0.0–1.0 |
| `discord.voice_fx.ambient_path` | str | ```` | master switch for the mixer subsystem play the idle "thinking" bed while tools run custom loop audio file; "" = synthesised pad |
| `discord.voice_fx.duck_gain` | float | `0.06` | master switch for the mixer subsystem play the idle "thinking" bed while tools run custom loop audio file; "" = synthesised pad idle bed loudness, 0.0–1.0 ambient loudness while speech plays |
| `discord.voice_fx.enabled` | bool | `false` | master switch for the mixer subsystem |
| `discord.voice_fx.speech_gain` | float | `1.0` | master switch for the mixer subsystem play the idle "thinking" bed while tools run custom loop audio file; "" = synthesised pad idle bed loudness, 0.0–1.0 ambient loudness while speech plays TTS / ack loudness, 0.0–1.0 |
| `discord.voice_playback_timeout_seconds` | int | `120` | Minimum seconds before force-stopping a VC playback; the adapter probes clip duration and extends this floor so long TTS isn't cut off. |
| `discord.websocket_event_max_silence_seconds` | int | `14400` | Dispatch-side dimension: a socket that ACKs heartbeats but delivers no events for this long is treated as deaf. 4 h absorbs a quiet server overnight; 0 disables it. |
| `discord.websocket_heartbeat_ack_max_age_seconds` | int | `60` | — |
| `discord.websocket_liveness_failure_threshold` | int | `2` | — |
| `discord.websocket_liveness_interval_seconds` | int | `15` | add 👀/✅/❌ reactions to messages during processing Gateway transport health probe: inspects the WebSocket's ready/open/heartbeat state (never REST) as proof events still arrive. Any value 0 disables it. |
| `discord.websocket_max_latency_seconds` | int | `30` | — |

### `display`

| Path | Type | Default | Notes |
|---|---|---|---|
| `display` | section | `{}` | — |
| `display.answer_wrap` | str | ``word`` | `hermes`/`hermes chat` launches "cli" (prompt_toolkit REPL) \| "tui" (Ink); --cli, --tui, HERMES_TUI=1 win. cli_layout = the REPL's look: "modern" (glyph rows, status under the composer) \| "classic" (boxed panels). answer_wrap: word \| terminal (cli.mdx) |
| `display.background_process_notifications` | str | ``concise`` | Gateway notices when a terminal(background=true) process finishes: "concise" (one line; failures append an output tail) \| "all" (running updates + final raw output) \| "result" (final raw only) \| "error" (raw only on non-zero exit) \| "off". |
| `display.battery` | bool | `false` | $ cost in the status bar battery read-out first in status bar; no-op w/o battery |
| `display.bell_on_complete` | bool | `false` | next-prompt ghost text, one cached request |
| `display.bell_on_prompt` | bool | `false` | next-prompt ghost text, one cached request bell when a blocking prompt opens (clarify/approval/sudo) |
| `display.busy_input_mode` | str | ``interrupt`` | interrupt \| queue \| steer |
| `display.busy_steer_ack_enabled` | bool | `true` | interrupt \| queue \| steer steer mode: false hides only the "Steered into current run" bubble; steering itself still happens. |
| `display.cli_layout` | str | ``modern`` | `hermes`/`hermes chat` launches "cli" (prompt_toolkit REPL) \| "tui" (Ink); --cli, --tui, HERMES_TUI=1 win. cli_layout = the REPL's look: "modern" (glyph rows, status under the composer) \| "classic" (boxed panels). answer_wrap: word \| terminal (cli.mdx) |
| `display.cli_multiline_shortcuts` | bool | `true` | Classic CLI multiline beyond Alt+Enter: Ctrl+J newline, trailing backslash+Enter continues, Shift+Enter reported distinctly. False restores the c-j submit fallback for POSIX PTYs whose plain Enter arrives as LF. |
| `display.cli_rebuild_scrollback_on_redraw` | bool | `false` | Also clear terminal scrollback on classic-CLI full redraw/resize recovery; enable when a terminal/tmux stack stamps stale prompt chrome into scrollback. |
| `display.cli_refresh_interval` | float | `1.0` | Seconds between idle prompt_toolkit redraws in the classic CLI; keeps wall-clock status-bar read-outs ticking and the bottom chrome from going stale. 0 disables it if it fights terminal auto-scroll in non-fullscreen mode. See #45592. |
| `display.compact` | bool | `false` | — |
| `display.credits_notices` | bool | `true` | Nous credits status-bar notices (usage bands, grant-spent, depleted/restored). False mutes them; balance data and /usage keep working. |
| `display.ephemeral_system_ttl` | int | `0` | Auto-delete EphemeralReply system notices ("✨ New session started!", …) after N seconds where deletion is supported (Telegram; others ignore). Agent responses are never touched. 0 = disabled. |
| `display.file_mutation_verifier` | bool | `true` | one-line scrollback summary of resolved approval/clarify prompts inline diff previews for write_file/patch/skill_manage CLI/TUI transcript images (attachments, tool results): auto\|kitty\|iterm\|unicode\|off Append a one-line advisory to the final response when a write_file/patch failed this turn and was never superseded by a successful write to the same path (catches "half the parallel patches failed, model claims success"). |
| `display.final_response_markdown` | str | ``strip`` | message timestamps (CLI labels, TUI rows, desktop transcript) strftime format, e.g. "%b-%d %H:%M" render \| strip \| raw |
| `display.focus_saved_tool_progress` | str | ``all`` | — |
| `display.focus_view` | bool | `false` | $ cost in the status bar battery read-out first in status bar; no-op w/o battery Focus view (/verbose focus): display-only. Pins tool_progress to "off", reports per-turn hidden-line count, pins a "focus" status segment. focus_saved_tool_progress holds the mode /verbose focus off restores. Never affects what the model sees (focus_view.py). |
| `display.friendly_tool_labels` | bool | `true` | enable /verbose command in messaging gateway display.tool_progress_overrides is deprecated (use display.platforms); a user-set value is still honored at runtime and folded into platforms by migration. max chars for tool call previews (0 = no limit) Human-phrased status labels for built-in tools ("Reading <file>") in CLI spinner and gateway/desktop tool-progress; custom/plugin/MCP tools use the raw preview. |
| `display.inline_diffs` | bool | `true` | one-line scrollback summary of resolved approval/clarify prompts inline diff previews for write_file/patch/skill_manage |
| `display.inline_images` | str | ``auto`` | one-line scrollback summary of resolved approval/clarify prompts inline diff previews for write_file/patch/skill_manage CLI/TUI transcript images (attachments, tool results): auto\|kitty\|iterm\|unicode\|off |
| `display.interface` | str | ``cli`` | `hermes`/`hermes chat` launches "cli" (prompt_toolkit REPL) \| "tui" (Ink); --cli, --tui, HERMES_TUI=1 win. cli_layout = the REPL's look: "modern" (glyph rows, status under the composer) \| "classic" (boxed panels). answer_wrap: word \| terminal (cli.mdx) |
| `display.interim_assistant_messages` | bool | `true` | Gateway: natural mid-turn assistant status messages. Desktop: keep mid-turn narration between tool calls instead of collapsing to the final message. |
| `display.language` | str | ``en`` | UI language for static messages (approval prompts, some gateway slash replies); not agent responses/logs/tool outputs. en, zh, ja, de, es, fr, tr, uk; unknown → en. |
| `display.memory_notifications` | str | ``on`` | Background self-improvement notices in chat: "off" (review still runs) \| "on" (generic "💾 Memory updated") \| "verbose" (content preview). Per-platform via display.platforms.<platform>.memory_notifications. |
| `display.persist_prompts` | bool | `true` | one-line scrollback summary of resolved approval/clarify prompts |
| `display.persistent_output` | bool | `true` | message timestamps (CLI labels, TUI rows, desktop transcript) strftime format, e.g. "%b-%d %H:%M" render \| strip \| raw Preserve recent classic-CLI output across Ctrl+L, /redraw and resize clears; disable if an emulator misbehaves with replayed scrollback. |
| `display.persistent_output_max_lines` | int | `200` | — |
| `display.personality` | str | ```` | — |
| `display.pet` | section | `{}` | Petdex animated mascot (github.com/crafter-station/petdex): cosmetic sprite across CLI/TUI/desktop, managed with `hermes pets`. No effect on prompt caching. |
| `display.pet.enabled` | bool | `false` | — |
| `display.pet.render_mode` | str | ``auto`` | active pet slug in get_hermes_home()/pets/; empty → first installed auto (detect kitty/iTerm2/sixel, else unicode half-blocks) \| kitty \| iterm \| sixel \| unicode \| off |
| `display.pet.scale` | float | `0.33` | Size scalar relative to native 192×208 frames, shared by desktop canvas and CLI/TUI column width. Half-block fallback clamps to a legibility floor. |
| `display.pet.slug` | str | ```` | active pet slug in get_hermes_home()/pets/; empty → first installed |
| `display.pet.unicode_cols` | int | `0` | Hard override for terminal column width; 0 = derive from scale. |
| `display.platforms` | section | `{}` | Per-platform display/streaming overrides; unset keys fall through to the global. Telegram has smooth native draft streaming (on); Discord/Slack only edit-based streaming, which flickers (off). Gap-fillers only: explicit user values win, and the global streaming.enabled master switch still gates everything. |
| `display.platforms.discord` | section | `{}` | — |
| `display.platforms.discord.streaming` | bool | `false` | — |
| `display.platforms.slack` | section | `{}` | — |
| `display.platforms.slack.streaming` | bool | `false` | — |
| `display.platforms.telegram` | section | `{}` | — |
| `display.platforms.telegram.streaming` | bool | `true` | — |
| `display.program_resume` | bool | `true` | next-prompt ghost text, one cached request bell when a blocking prompt opens (clarify/approval/sudo) OSC 7501 status & OSC 7577 resume reports |
| `display.program_status` | bool | `true` | next-prompt ghost text, one cached request bell when a blocking prompt opens (clarify/approval/sudo) OSC 7501 status & OSC 7577 resume reports |
| `display.prompt_suggestions` | bool | `true` | next-prompt ghost text, one cached request |
| `display.reasoning_full` | bool | `false` | Post-response "Reasoning" recap collapses to 10 lines; true prints it all (live streaming is always full). |
| `display.reasoning_style` | str | ``code`` | Reasoning summary rendering: "code" (💭 fenced block) \| "blockquote" ("> ") \| "subtext" ("-# " Discord small grey text; Discord's default). Per-platform via display.platforms.<platform>.reasoning_style. |
| `display.resume_display` | str | ``full`` | — |
| `display.resume_exchanges` | int | `10` | Recap tuning for /resume and startup resume. max user+assistant pairs to show |
| `display.resume_last_session` | bool | `true` | Desktop reopens the last chat/page on cold start (also in Settings → Appearance). |
| `display.resume_max_assistant_chars` | int | `200` | Recap tuning for /resume and startup resume. max user+assistant pairs to show truncate user message text truncate non-last assistant text |
| `display.resume_max_assistant_lines` | int | `3` | Recap tuning for /resume and startup resume. max user+assistant pairs to show truncate user message text truncate non-last assistant text truncate non-last assistant lines |
| `display.resume_max_user_chars` | int | `300` | Recap tuning for /resume and startup resume. max user+assistant pairs to show truncate user message text |
| `display.resume_skip_tool_only` | bool | `true` | Recap tuning for /resume and startup resume. max user+assistant pairs to show truncate user message text truncate non-last assistant text truncate non-last assistant lines Skip tool-call-only assistant entries in the recap so it isn't dominated by `[2 tool calls: ...]` lines; False shows them inline. |
| `display.runtime_footer` | section | `{}` | Gateway runtime footer on the FINAL message, e.g. `model · 68% · ~/projects/hermes`. Per-platform: display.platforms.<platform>.runtime_footer. |
| `display.runtime_footer.enabled` | bool | `false` | — |
| `display.runtime_footer.fields` | list | `[`model`, `context_pct`, `cwd`]` | order shown; drop any to hide. Opt-in extras: latency, served_model (alias → the deployment a routing proxy reported / Hermes' fallback route). |
| `display.show_commentary` | bool | `true` | Codex Responses commentary channel: true delivers completed commentary as mid-turn interim updates; false routes it to reasoning (visible only with show_reasoning). |
| `display.show_cost` | bool | `false` | $ cost in the status bar |
| `display.show_reasoning` | bool | `true` | next-prompt ghost text, one cached request bell when a blocking prompt opens (clarify/approval/sudo) OSC 7501 status & OSC 7577 resume reports Stream reasoning live before the response; otherwise thinking models show a bare spinner. |
| `display.skin` | str | ``default`` | — |
| `display.spinner_token_flow` | bool | `true` | CLI-only: cumulative turn output tokens on the live spinner ("· ↓ 1.2k tok"). |
| `display.status_bar` | section | `{}` | CLI/TUI status bar fields. Non-empty = only listed fields show (built-in order kept, config controls visibility not ordering); empty = default set. Available: model, context_detail, context_pct, cache_hit, latency, tps, compressions, bg_tasks, bg_processes, bg_subagents, goal, git_branch (⎇ current branch, opt-in only), duration, prompt_elapsed, idle_since, focus, yolo, stash, battery, title, total_tokens (session Σ, opt-in only). Narrow terminals still drop context_detail/prompt_elapsed/idle_since. |
| `display.status_bar.fields` | list | `[]` | — |
| `display.status_phrases` | dict | `{}` | Custom long-running status phrases. Defaults: gateway/assets/status_phrases.yaml. `path`/`paths` = HERMES_HOME-relative YAML files/dirs (or conventional status_phrases.yaml / status_phrases/*.yaml). Keys: status, generic. mode: "append" (default) \| "replace". Per-platform: display.platforms.<platform>.status_phrases. |
| `display.streaming` | bool | `false` | — |
| `display.suppress_warning_notifications` | bool | `false` | Engine warning/failure notifications stay visible unless an operator opts in. Does not suppress task results, manual commands, or existing logs. |
| `display.timestamp_format` | str | ``%H:%M`` | message timestamps (CLI labels, TUI rows, desktop transcript) strftime format, e.g. "%b-%d %H:%M" |
| `display.timestamps` | bool | `false` | message timestamps (CLI labels, TUI rows, desktop transcript) |
| `display.tool_preview_length` | int | `0` | enable /verbose command in messaging gateway display.tool_progress_overrides is deprecated (use display.platforms); a user-set value is still honored at runtime and folded into platforms by migration. max chars for tool call previews (0 = no limit) |
| `display.tool_progress_command` | bool | `false` | enable /verbose command in messaging gateway |
| `display.tool_progress_grouping` | str | ``accumulate`` | Gateway tool-progress grouping where edits are supported: "accumulate" edits one bubble \| "separate" one message per tool (noisier). Needs tool_progress enabled. Per-platform: display.platforms.<platform>.tool_progress_grouping. |
| `display.tui_agents_nudge` | bool | `true` | One-time TUI hint ("subagents working · /agents to watch live") on first delegation. |
| `display.tui_auto_resume_recent` | bool | `false` | `hermes --tui` auto-resumes the most recent human-facing session (like `hermes -c`). HERMES_TUI_RESUME=<id> always wins. |
| `display.tui_native` | bool | `false` | `hermes`/`hermes chat` launches "cli" (prompt_toolkit REPL) \| "tui" (Ink); --cli, --tui, HERMES_TUI=1 win. cli_layout = the REPL's look: "modern" (glyph rows, status under the composer) \| "classic" (boxed panels). answer_wrap: word \| terminal (cli.mdx) Native TUI uses the terminal's primary buffer and scrollback instead of the custom alternate-screen viewport. Flags win: `--native` / `--tui-native` and `--cli`. |
| `display.tui_status_indicator` | str | ``kaomoji`` | TUI busy indicator: kaomoji \| emoji \| unicode (braille) \| ascii. `/statusbar indicator <style>`. |
| `display.turn_completion_explainer` | bool | `true` | Append a one-line explanation when a turn ends with no usable reply (empty after retries, truncated stream, pending tool result, iteration/budget limit) instead of the bare "(empty)" sentinel. |
| `display.turn_summary` | bool | `true` | CLI-only post-turn line: "⋯ 12.4s · edited 2 files +18 -3 · read 4 files · ran 3 commands". Never in quiet/non-interactive or gateway surfaces (own footer). |
| `display.user_message_preview` | section | `{}` | CLI: submitted user-message lines echoed to scrollback |
| `display.user_message_preview.first_lines` | int | `2` | CLI: submitted user-message lines echoed to scrollback |
| `display.user_message_preview.last_lines` | int | `2` | — |
| `display.vim_mode` | bool | `false` | Vi/vim keybindings in the CLI input composer (config-only, no slash command). Off by default, preserving prompt_toolkit's standard emacs bindings. |

### `doctor`

| Path | Type | Default | Notes |
|---|---|---|---|
| `doctor` | section | `{}` | — |
| `doctor.live_probe_timeout` | int | `10` | Per-probe timeout (seconds) for `hermes doctor --live` real-call probes. |

### `fallback`

| Path | Type | Default | Notes |
|---|---|---|---|
| `fallback` | section | `{}` | min_switch_reset_seconds: opt-in (0 = off). When a rate-limited primary declares a reset sooner than this many seconds, stay on it (the retry backoff rides out the window) instead of switching the turn to a fallback model. |
| `fallback.min_switch_reset_seconds` | int | `0` | — |

### `fallback_providers`

| Path | Type | Default | Notes |
|---|---|---|---|
| `fallback_providers` | list | `[]` | — |

### `file_read_max_chars`

| Path | Type | Default | Notes |
|---|---|---|---|
| `file_read_max_chars` | int | `100000` | Max chars per read_file call; larger reads are rejected with offset+limit guidance. 100K chars ≈ 25–35K tokens. |

### `gateway`

| Path | Type | Default | Notes |
|---|---|---|---|
| `gateway` | section | `{}` | Gateway settings (messaging platforms: Telegram, Discord, Slack, ...). |
| `gateway.allow_all_users` | bool | `false` | Allow all users without allowlists (security opt-in). |
| `gateway.api_port` | int | `0` | Gateway settings (messaging platforms: Telegram, Discord, Slack, ...). client-auto-started gateway only; 0 disables native clients' private loopback listener; 0 = ephemeral, pin it for an OS sandbox |
| `gateway.api_server` | section | `{}` | OpenAI-compatible API server platform (gateway/platforms/api_server.py). |
| `gateway.api_server.history_tool_output_max_chars` | int | `0` | Cap (chars) on each tool output and tool-call argument string in the stored /v1/responses conversation history used for previous_response_id chaining. The stored history is cumulative, so a few large tool outputs can make one response_store.db write several hundred KB. 0 = store tool outputs verbatim (default: the capped text is what the model is replayed on the next turn). |
| `gateway.api_server.max_concurrent_runs` | int | `10` | OpenAI-compatible API server platform (gateway/platforms/api_server.py). Max concurrent agent runs. Requests to /v1/chat/completions, /v1/responses, and /v1/runs beyond this get HTTP 429 + Retry-After, bounding CPU/memory/LLM-quota exhaustion from a request flood. 0 = no cap. |
| `gateway.auto_multiplex_migration` | bool | `true` | May `hermes update` fold this install onto a multiplexed default gateway by itself? True (the default) keeps today's behaviour: a multi-profile install whose secondaries run their own gateways is migrated automatically after an update when nothing blocks it. Set to False to choose WHEN you converge, not whether: the fold is left to you to run by hand (it is not an opt-out from the one-gateway-per-host model, which has none). Only the AUTOMATIC path reads this: `hermes gateway migrate --multiplex` is explicit and proceeds. |
| `gateway.bot_loop_guard` | section | `{}` | Bot-to-bot loop guard: max_events per window before a cooldown; max_hops bot messages per exchange. |
| `gateway.bot_loop_guard.bot_replies_expect_reply` | bool | `false` | Bot-to-bot loop guard: max_events per window before a cooldown; max_hops bot messages per exchange. |
| `gateway.bot_loop_guard.cooldown_seconds` | int | `600` | Bot-to-bot loop guard: max_events per window before a cooldown; max_hops bot messages per exchange. |
| `gateway.bot_loop_guard.enabled` | bool | `true` | Bot-to-bot loop guard: max_events per window before a cooldown; max_hops bot messages per exchange. |
| `gateway.bot_loop_guard.max_events` | int | `20` | Bot-to-bot loop guard: max_events per window before a cooldown; max_hops bot messages per exchange. |
| `gateway.bot_loop_guard.max_hops` | int | `4` | Bot-to-bot loop guard: max_events per window before a cooldown; max_hops bot messages per exchange. |
| `gateway.bot_loop_guard.window_seconds` | int | `300` | Bot-to-bot loop guard: max_events per window before a cooldown; max_hops bot messages per exchange. |
| `gateway.delivery_ledger` | bool | `true` | null \| install \| decline; never authorizes ordinary launch installation. Durable delivery-obligation ledger: final responses are recorded in state.db around the platform send; a gateway that died between finalize and platform ACK redelivers on next boot (ambiguous cases carry a "recovered reply — may be a duplicate" marker; at-least-once). Disable to lose in-flight final responses. |
| `gateway.loop_watchdog` | bool | `true` | Event-loop liveness watchdog: a daemon thread probes the asyncio loop; after consecutive missed probes it dumps all-thread stacks and hard-exits with the service-restart code so systemd/launchd revives the process instead of leaving a wedged-but-alive zombie. Set to false to disable. See #69089. |
| `gateway.loop_watchdog_max_strikes` | int | `3` | — |
| `gateway.loop_watchdog_probe_interval_s` | float | `30.0` | Watchdog tuning (defaults mirror gateway/shutdown_watchdog.py): probe_interval = seconds between probes; probe_timeout = seconds before an unprocessed probe counts as a miss; max_strikes = consecutive misses before hard-exit 75 (~90-120s of sustained loop block at the defaults). |
| `gateway.loop_watchdog_probe_timeout_s` | float | `10.0` | — |
| `gateway.max_inbound_media_bytes` | int | `134217728` | Max bytes of inbound image/audio/video the gateway buffers into RAM and caches to disk. Media is read fully into memory first, so unbounded uploads (Discord Nitro: 500 MB) or huge remote URLs (incl. image URLs in agent replies) can OOM-kill constrained deployments. Enforced in gateway/platforms/base.py for every adapter. 0 = no cap. Default 128 MiB. |
| `gateway.media_delivery_allow_dirs` | list | `[]` | Extra roots (project/scratch dirs, mounted shares) from which bare file paths may be uploaded; the Hermes cache is always trusted. List of absolute paths or one os.pathsep-separated string; tildes expanded. Bridged to HERMES_MEDIA_ALLOW_DIRS. Honored in both modes. |
| `gateway.message_timestamps` | section | `{}` | Prefix user messages IN THE MODEL'S CONTEXT with a timestamp (e.g. "[Tue 2026-04-28 13:40:53 CEST]") for temporal awareness. Persisted transcripts stay clean (timestamp is message metadata regardless), so enabling later surfaces past send-times too. |
| `gateway.message_timestamps.enabled` | bool | `false` | Prefix user messages IN THE MODEL'S CONTEXT with a timestamp (e.g. "[Tue 2026-04-28 13:40:53 CEST]") for temporal awareness. Persisted transcripts stay clean (timestamp is message metadata regardless), so enabling later surfaces past send-times too. |
| `gateway.multiplex_profiles` | bool | `true` | One gateway for every profile on this host: the DEFAULT profile's gateway also connects each named profile's bots (their own .env / config.yaml, per-profile secret scope) and stamps the profile into session keys. This is the ONLY supported topology — there is no `false` opt-out any more: an explicit `false` still parses (it is the runtime mode flag every scoped code path reads) but is warned about and IGNORED for process topology, and `hermes gateway migrate --multiplex` folds any per-profile fleet that is left. An UNSET key is a request, not a verdict: at boot the gateway runs the migration preflight and stays standalone (logging why) while a secondary still runs its own gateway or a blocker exists, then converges once that is resolved. TWO things DO change on a host that had pinned `false`, and neither is a process: • INGRESS — `/p/<profile>/` on the default listener goes 404 -> served (gateway/api_server.py::_resolve_request_profile, gateway/webhook.py). A host that opted out GAINS that HTTP surface; it is authenticated exactly like the default profile's, but it is new reachable surface, so audit any reverse proxy that assumed /p/ was dead. • SECRET SCOPE — eager multi-profile activation no longer consults the flag (tui_gateway/launch_profile_policy.py), so a host with a leftover servable profile dir flips eager=false/reads-open -> eager=true/fail-closed: an UNSCOPED `get_secret` now raises UnscopedSecretError, and a key that lives ONLY in the unit's `Environment=` (no .env) disappears from file-built scopes. A genuinely single-profile host never activates and is byte-identical. Two profiles configuring the same bot token cannot be served together — the duplicate adapter is parked; `hermes profile create --clone` therefore leaves messaging channels behind unless --clone-channels is passed. |
| `gateway.platform_connect_timeout` | int | `30` | Seconds the gateway waits for a single messaging platform to finish connecting during startup (and on reconnect). Discord in particular can blow past the old fixed 30s when an account has many slash commands to sync (#19776: 90-173 skills → ~28-31s sync). Raise this if your gateway hits "discord connect timed out" / "Timeout waiting for connection to Discord" restart loops. ``0`` or negative disables the timeout entirely (wait indefinitely). Bridged to HERMES_GATEWAY_PLATFORM_CONNECT_TIMEOUT, which wins if set explicitly. |
| `gateway.profile_routes` | list | `[]` | Route inbound chats of the default profile's bots to another profile (gateway/profile_routing.py): [{profile, platform, chat_id\|user_id\|guild_id\|...}]. Most-specific match wins; only read by the multiplexing default gateway. |
| `gateway.respawn_storm` | section | `{}` | Respawn-storm circuit breaker (complements restart_loop_guard): counts (re)starts in a sliding window and sleeps an exponential backoff before booting so a crash-looping supervisor can't hammer the process. max_starts <= 0 disables. Env escape hatches: HERMES_GATEWAY_MAX_STARTS / HERMES_GATEWAY_START_WINDOW_S. |
| `gateway.respawn_storm.max_starts` | int | `5` | Respawn-storm circuit breaker (complements restart_loop_guard): counts (re)starts in a sliding window and sleeps an exponential backoff before booting so a crash-looping supervisor can't hammer the process. max_starts <= 0 disables. Env escape hatches: HERMES_GATEWAY_MAX_STARTS / HERMES_GATEWAY_START_WINDOW_S. |
| `gateway.respawn_storm.window_seconds` | int | `120` | Respawn-storm circuit breaker (complements restart_loop_guard): counts (re)starts in a sliding window and sleeps an exponential backoff before booting so a crash-looping supervisor can't hammer the process. max_starts <= 0 disables. Env escape hatches: HERMES_GATEWAY_MAX_STARTS / HERMES_GATEWAY_START_WINDOW_S. |
| `gateway.restart_loop_guard` | section | `{}` | Auto-resume restart-loop breaker. A supervisor-revived gateway auto-resumes the SIGTERM-interrupted session; if that turn keeps triggering the kill, boots no more than `max_gap_seconds` apart (floored by `window_seconds`) chain, and after `max_restarts` auto-resume is SKIPPED for that boot (inbound messages still served). Gap-based chaining also catches SLOW ~150s crash cycles. max_restarts=0 disables. |
| `gateway.restart_loop_guard.max_gap_seconds` | int | `300` | Auto-resume restart-loop breaker. A supervisor-revived gateway auto-resumes the SIGTERM-interrupted session; if that turn keeps triggering the kill, boots no more than `max_gap_seconds` apart (floored by `window_seconds`) chain, and after `max_restarts` auto-resume is SKIPPED for that boot (inbound messages still served). Gap-based chaining also catches SLOW ~150s crash cycles. max_restarts=0 disables. |
| `gateway.restart_loop_guard.max_restarts` | int | `3` | Auto-resume restart-loop breaker. A supervisor-revived gateway auto-resumes the SIGTERM-interrupted session; if that turn keeps triggering the kill, boots no more than `max_gap_seconds` apart (floored by `window_seconds`) chain, and after `max_restarts` auto-resume is SKIPPED for that boot (inbound messages still served). Gap-based chaining also catches SLOW ~150s crash cycles. max_restarts=0 disables. |
| `gateway.restart_loop_guard.window_seconds` | int | `60` | Auto-resume restart-loop breaker. A supervisor-revived gateway auto-resumes the SIGTERM-interrupted session; if that turn keeps triggering the kill, boots no more than `max_gap_seconds` apart (floored by `window_seconds`) chain, and after `max_restarts` auto-resume is SKIPPED for that boot (inbound messages still served). Gap-based chaining also catches SLOW ~150s crash cycles. max_restarts=0 disables. |
| `gateway.scale_to_zero` | section | `{}` | Scale-to-zero idle TIMEOUT only. When an instance is opted in via the NAS "Labs" toggle (HERMES_SCALE_TO_ZERO env stamp) AND messaging is relay-only/absent AND a wakeUrl is registered, the relay transport goes dormant so the platform (e.g. Fly autostop) can suspend the machine; it wakes on the wakeUrl poke. Enablement is the Labs toggle, never a config key. 0/negative = default. |
| `gateway.scale_to_zero.idle_timeout_minutes` | int | `2` | Scale-to-zero idle TIMEOUT only. When an instance is opted in via the NAS "Labs" toggle (HERMES_SCALE_TO_ZERO env stamp) AND messaging is relay-only/absent AND a wakeUrl is registered, the relay transport goes dormant so the platform (e.g. Fly autostop) can suspend the machine; it wakes on the wakeUrl poke. Enablement is the Labs toggle, never a config key. 0/negative = default. |
| `gateway.service_install_choice` | null | `null` | null \| install \| decline; never authorizes ordinary launch installation. |
| `gateway.sessiondb_loop_guard` | str | ``off`` | Debug: flag SessionDB calls made on the event loop ("warn" logs each site once, "raise" fails it). |
| `gateway.signal_interrupt_grace_timeout` | int | `1` | Gateway settings (messaging platforms: Telegram, Discord, Slack, ...). client-auto-started gateway only; 0 disables native clients' private loopback listener; 0 = ephemeral, pin it for an OS sandbox Seconds a SIGTERM-interrupted agent unwinds before teardown (short: service stop budgets). |
| `gateway.startup_watchdog` | bool | `true` | Startup-liveness watchdog: stdlib-only daemon thread armed at process entry that hard-exits 75 if the loop isn't live within the deadline. Armed before config loads, so run_gateway() bridges these to HERMES_STARTUP_WATCHDOG / HERMES_STARTUP_WATCHDOG_TIMEOUT_S and re-arms the live handle; explicit env wins. |
| `gateway.startup_watchdog_timeout_seconds` | int | `300` | — |
| `gateway.strict` | bool | `false` | Media delivery. False: any emitted file path is delivered natively unless under the credential/system denylist (/etc, /proc, ~/.ssh, ~/.aws, ~/.hermes/.env, auth.json). True: files must be under the Hermes cache, media_delivery_allow_dirs, or fresher than trust_recent_files_seconds — recommended for public-facing gateways so prompt injection can't exfiltrate host secrets. Bridged to HERMES_MEDIA_DELIVERY_STRICT. |
| `gateway.trust_env` | bool | `true` | Let adapters read HTTP_PROXY/HTTPS_PROXY/NO_PROXY/SSL_CERT_FILE from the environment and auto-detect generic/macOS system proxies. False when the gateway inherits a proxy it must not use (e.g. a scheduled task picking up a Clash/V2Ray HTTP_PROXY -> "Cannot connect to host 127.0.0.1:7890"). Per-platform vars (DISCORD_PROXY, TELEGRAM_PROXY, ...) are still honored. |
| `gateway.trust_recent_files` | bool | `true` | Trust files whose mtime is within trust_recent_files_seconds even outside the cache/ allowlist (e.g. `pandoc -o /tmp/report.pdf`); system paths stay blocked. False = pure-allowlist mode. Bridged to HERMES_MEDIA_TRUST_RECENT_FILES. Only consulted when strict is true. |
| `gateway.trust_recent_files_seconds` | int | `600` | Recency window in seconds; 600 covers a multi-tool turn. Bridged to HERMES_MEDIA_TRUST_RECENT_SECONDS. Only consulted when strict is true. |
| `gateway.unmanaged_idle_exit_seconds` | int | `600` | Gateway settings (messaging platforms: Telegram, Discord, Slack, ...). client-auto-started gateway only; 0 disables |
| `gateway.write_sessions_json` | bool | `true` | Keep writing the legacy ~/.hermes/sessions/sessions.json mirror of the routing index (primary copy: state.db gateway_routing table). True for external tooling and downgrade safety; False stops producing the file. |

### `goals`

| Path | Type | Default | Notes |
|---|---|---|---|
| `goals` | section | `{}` | Goals — persistent cross-turn /goal loop: after each turn an aux-model judge checks if the goal is satisfied, else a continuation prompt re-enters the session until done, budget exhausted, or paused. Judge failures fail OPEN; the budget is the backstop. |
| `goals.max_turns` | int | `250` | Max continuation turns before auto-pause (/goal resume) — guards against judge false negatives and unbounded spend. |

### `hooks`

| Path | Type | Default | Notes |
|---|---|---|---|
| `hooks` | dict | `{}` | Shell-script hooks: event name (pre_tool_call, post_tool_call, pre_llm_call, subagent_stop, ...) -> list of {matcher, command, timeout}. First run of a new command prompts for consent; approvals persist in ~/.hermes/shell-hooks-allowlist.json. Schema + examples: apps/docs/content/en/user-guide/features/hooks.md. |

### `hooks_auto_accept`

| Path | Type | Default | Notes |
|---|---|---|---|
| `hooks_auto_accept` | bool | `false` | Auto-accept shell-hook registrations without a TTY prompt (also --accept-hooks or HERMES_ACCEPT_HOOKS=1). Gateway/cron/non-interactive runs need one of these to pick up newly-added hooks. |

### `hosted_rooms`

| Path | Type | Default | Notes |
|---|---|---|---|
| `hosted_rooms` | section | `{}` | Native hosted-room Discussion ceilings, shared by all members per discussion. Positive integers only (no unlimited/0). Read from the root owner's config at service startup for all hosted rooms; restart the owning service after changing them. |
| `hosted_rooms.discussion` | section | `{}` | — |
| `hosted_rooms.discussion.max_messages` | int | `10` | — |
| `hosted_rooms.discussion.max_rounds` | int | `3` | — |

### `human_delay`

| Path | Type | Default | Notes |
|---|---|---|---|
| `human_delay` | section | `{}` | — |
| `human_delay.max_ms` | int | `2500` | — |
| `human_delay.min_ms` | int | `800` | — |
| `human_delay.mode` | str | ``off`` | — |

### `kanban`

| Path | Type | Default | Notes |
|---|---|---|---|
| `kanban` | section | `{}` | Kanban multi-agent coordination. The dispatcher ticks every N seconds, reclaims stale claims, promotes dependency-satisfied todos to ready, and fires `hermes -p <assignee> chat -q ...` per claimable task. Run ONE dispatcher per profile; two on the same kanban.db race for claims. |
| `kanban.auto_decompose` | bool | `true` | Auto-run the decomposer on Triage tasks every tick. False = manual via `hermes kanban decompose <id>` or the dashboard's Decompose button. |
| `kanban.auto_decompose_per_tick` | int | `3` | Max triage tasks decomposed per tick, bounding the aux-LLM burst from a bulk load. Excess defers to the next tick. |
| `kanban.auto_subscribe_on_create` | bool | `true` | Auto-subscribe the originating gateway/TUI session to completion + block events when kanban_create is called from a session with a persistent delivery channel. Disable for profiles that prefer explicit kanban_notify-subscribe calls per task. |
| `kanban.default_assignee` | str | ```` | Assignee when the orchestrator can't match one to an installed profile; "" = default profile. A task never ends up with assignee=None. |
| `kanban.dispatch_in_gateway` | bool | `true` | Run the dispatcher inside the gateway process (~300µs per idle tick). False only if you run it as a separate unit or don't want the gateway spawning workers. |
| `kanban.dispatch_interval_seconds` | int | `60` | Seconds between dispatcher ticks. Lower = snappier pickup; higher = less SQL pressure. |
| `kanban.dispatch_profiles` | null | `null` | Per-home claim allowlist for boards shared across Hermes homes (#110995): profile names this home's dispatcher may claim (list or comma-separated string). None = any existing profile is claimable. Set = fail-closed (an empty list claims nothing). Every home has a root profile named "default", so on a shared kanban.db every home can otherwise claim default-assigned cards. |
| `kanban.dispatch_stale_timeout_seconds` | int | `14400` | Running tasks with no heartbeat (last_heartbeat_at) for this many seconds are reclaimed to ready on the next tick; a still-running local worker is terminated first. 0 = off. |
| `kanban.done_sub_retention_days` | int | `30` | Notify subscriptions survive `done` (completion is reversible) and are removed on archive. On boards that never archive, the notifier GC purges subscriptions for tasks done with no activity for this many days so stale rows aren't scanned forever. 0 = off. |
| `kanban.failure_limit` | int | `2` | Auto-block after this many consecutive non-success attempts (spawn_failed, timed_out, crashed) for the same task/profile. Reassignment resets the streak. |
| `kanban.max_in_progress` | null | `null` | Global cap: positive int = the HOST never has more than N tasks 'running' across all boards and both dispatch lanes. None = ~MemTotal / 512 MiB clamped to [2, 8]; where MemTotal is unreadable (macOS/Windows) None means no cap. Global concurrency cap (#33488): when set to a positive int, the HOST never has more than N tasks in 'running' at once — counted across every active board and across both the ready and review dispatch lanes (workers are OS processes sharing one machine's memory, so the cap bounds the machine, not each board; OOF-30). Unset (None) means "derive from system memory" (OOF-30/OOF-77): the dispatcher caps concurrency at roughly MemTotal / 512 MiB, clamped to [2, 8] — e.g. 2 workers on a 1 GiB VM. On hosts where total memory can't be read (macOS/Windows), unset falls back to no cap. Set an explicit value to override the derived default in either direction. |
| `kanban.max_in_progress_per_profile` | null | `null` | Per-profile cap: positive int = no single profile runs more than N workers even if the global caps allow; blocked tasks defer to the next tick. None = no per-profile cap. Useful when fan-out would saturate one profile's model/API quota/browser pool. Unset (None) means "no per-profile cap" — backward-compatible with existing installs. Useful for fan-out workflows that would otherwise saturate one profile's local model / API quota / browser pool while leaving other profiles idle. See #21582. |
| `kanban.notify_in_gateway` | bool | `true` | Poll and deliver Kanban subscriptions from this gateway. Disable on profiles that do not own notification subscriptions to avoid an idle five-second board probe. |
| `kanban.orchestrator_profile` | str | ```` | Profile for the root/orchestration task after Triage decomposition; "" = default profile. Does not control the decomposer LLM path (see auxiliary.kanban_decomposer). |
| `kanban.reconcile_orphans` | bool | `true` | Each tick, requeue 'running' cards with broken claim bookkeeping (claim_lock or claim_expires NULL with a dead worker) that TTL/crash/stale recovery can't see. False keeps orphans frozen for manual forensics. |
| `kanban.review_dispatch` | bool | `true` | Auto-claim tasks in the review column and spawn the assigned profile with the bundled sdlc-review skill. Disable where every review is done manually from the dashboard. |
| `kanban.worker_log_backup_count` | int | `1` | — |
| `kanban.worker_log_rotate_bytes` | int | `2097152` | Worker stdout/stderr log rotation at spawn time (2 MiB + one backup). Raise to keep more early failure evidence from long-running workers. |

### `local_runtime`

| Path | Type | Default | Notes |
|---|---|---|---|
| `local_runtime` | section | `{}` | Managed llama.cpp runtime (docs: user-guide/local-models): official binaries, one supervised llama-server in router mode. No context/VRAM knobs by design. |
| `local_runtime.backend` | str | ``auto`` | Engine versions and every dependent library are pinned by pm/lock.json. auto = CUDA on NVIDIA, Metal on macOS, Vulkan on other GPUs, else CPU. Explicit: cuda\|metal\|vulkan\|hip\|cpu. |
| `local_runtime.detect_ports` | list | `[]` | Router process: how many models may be resident at once. Port for the managed server. 0 = pick a free port at spawn. Extra ports detection probes for an external llama-server (besides 8080). |
| `local_runtime.enabled` | bool | `false` | Off = detection-only (Hermes still finds an external llama-server you run). |
| `local_runtime.models_max` | int | `4` | Router process: how many models may be resident at once. |
| `local_runtime.port` | int | `0` | Router process: how many models may be resident at once. Port for the managed server. 0 = pick a free port at spawn. |

### `logging`

| Path | Type | Default | Notes |
|---|---|---|---|
| `logging` | section | `{}` | File logging to ~/.hermes/logs/: agent.log captures INFO+, errors.log WARNING+. |
| `logging.backup_count` | int | `3` | File logging to ~/.hermes/logs/: agent.log captures INFO+, errors.log WARNING+. minimum level for agent.log: DEBUG, INFO, WARNING max size per log file before rotation rotated backups to keep |
| `logging.level` | str | ``INFO`` | File logging to ~/.hermes/logs/: agent.log captures INFO+, errors.log WARNING+. minimum level for agent.log: DEBUG, INFO, WARNING |
| `logging.max_size_mb` | int | `5` | File logging to ~/.hermes/logs/: agent.log captures INFO+, errors.log WARNING+. minimum level for agent.log: DEBUG, INFO, WARNING max size per log file before rotation |

### `loops`

| Path | Type | Default | Notes |
|---|---|---|---|
| `loops` | section | `{}` | Loops — /loop re-runs a prompt or slash command on a cadence in-session. Fixed interval fires on the user's clock; self-paced (no interval) starts at the floor and backs off exponentially while replies stop changing. |
| `loops.max_ticks` | int | `100` | smallest fixed interval; tighter cadences raised to it auto-pause after this many wakeups unless --times set; 0 = unlimited |
| `loops.min_interval_seconds` | int | `30` | smallest fixed interval; tighter cadences raised to it |
| `loops.self_paced_ceiling_seconds` | int | `900` | smallest fixed interval; tighter cadences raised to it auto-pause after this many wakeups unless --times set; 0 = unlimited Self-paced cadence bounds (seconds). |
| `loops.self_paced_floor_seconds` | int | `60` | smallest fixed interval; tighter cadences raised to it auto-pause after this many wakeups unless --times set; 0 = unlimited Self-paced cadence bounds (seconds). |

### `lsp`

| Path | Type | Default | Notes |
|---|---|---|---|
| `lsp` | section | `{}` | LSP diagnostics (pyright, gopls, rust-analyzer...) in the post-write lint check of write_file/patch. Runs only when the cwd or edited file is inside a git worktree; otherwise dormant and the in-process syntax check is the only tier. |
| `lsp.broken_retry_seconds` | float | `0.0` | After a server fails (spawn error or outer timeout) its (server, workspace root) pair is skipped. 0 = for the process lifetime (until `hermes lsp restart`); N = retried after N seconds, so one transient stall does not silence a workspace forever. |
| `lsp.enabled` | bool | `false` | Opt in before starting language servers, even when already installed. |
| `lsp.exclude_roots` | list | `[]` | Workspace roots (glob patterns, ~ expanded; a bare path also matches everything under it) where no language server runs at all, e.g. one huge monorepo whose server cannot finish in budget, while every other workspace keeps its diagnostics. Must be a list — any other shape logs a warning and skips LSP for every workspace until fixed. |
| `lsp.idle_timeout` | float | `600.0` | Idle seconds before a server is shut down (respawned on demand), so long- running processes don't accumulate stale children (hundreds of MB + pipe FDs each) across worktrees. 0 = keep servers for process lifetime. |
| `lsp.install_strategy` | str | ``manual`` | manual = use servers already in <HERMES_HOME>/lsp/bin/, Hermes tool envs or on PATH, download nothing; auto = also npm/go/pip-install a missing one there on first use; off = manual. |
| `lsp.package_manager` | str | ``npm`` | Node package manager for the npm-recipe servers: npm \| pnpm \| yarn. Installs still land in <HERMES_HOME>/lsp/node_modules; a configured manager that is not installed, or an unknown value, skips the install (no silent fallback to npm) so a pnpm/yarn supply-chain policy is never bypassed. |
| `lsp.servers` | dict | `{}` | Per-server overrides keyed by registry server_id (pyright, gopls...): disabled: true; command: ["path/to/server", "--stdio"] (bypasses auto- install); env: {...}; initialization_options: {...} (merged into LSP initializationOptions). A key that is NOT a built-in id declares a custom server (matched before the built-ins): command: ["my-ls", "--stdio"]; extensions: [".ext"]; optional root_markers: [...], language_id: "..." (didOpen languageId), description: "...". Manual install only. |
| `lsp.trusted_workspaces` | list | `[]` | Directories (~ expanded; everything under an entry counts) whose projects a language server may load code from: the project's own .venv/venv interpreter, node_modules TypeScript SDK, svelte.config.js, build files (cargo, Gradle, mix, ...). The worktree of the launch dir or the session's workspace (hermes -w, a Desktop project, terminal.cwd) is always trusted; in any other checkout (a clone the agent made) only servers that run no project code start, pinned to Hermes-side tools, and the npx tsc / rustfmt lint fallbacks are skipped. |
| `lsp.wait_mode` | str | ``document`` | Opt in before starting language servers, even when already installed. document = wait up to wait_timeout seconds for the current file's diagnostics; full = also request workspace-wide diagnostics (slower). |
| `lsp.wait_timeout` | float | `5.0` | — |
| `lsp.warmup_timeout` | float | `0.0` | Budget for the FIRST request against a workspace whose server is not running yet (spawn + initialize + the server's initial program build; tsserver on a large project can need a minute). Once the client is up, wait_timeout applies again. 0 = same as wait_timeout. |

### `matrix`

| Path | Type | Default | Notes |
|---|---|---|---|
| `matrix` | section | `{}` | — |
| `matrix.allowed_rooms` | str | ```` | require @mention to respond in rooms comma-separated room IDs answered without mention if set, ONLY respond in these room IDs (whitelist) |
| `matrix.free_response_rooms` | str | ```` | require @mention to respond in rooms comma-separated room IDs answered without mention |
| `matrix.require_mention` | bool | `true` | require @mention to respond in rooms |

### `mattermost`

| Path | Type | Default | Notes |
|---|---|---|---|
| `mattermost` | section | `{}` | — |
| `mattermost.allowed_channels` | str | ```` | require @mention to respond in channels comma-separated channel IDs answered without mention if set, ONLY respond in these channel IDs (whitelist) |
| `mattermost.channel_prompts` | dict | `{}` | require @mention to respond in channels comma-separated channel IDs answered without mention if set, ONLY respond in these channel IDs (whitelist) per-channel ephemeral system prompts |
| `mattermost.free_response_channels` | str | ```` | require @mention to respond in channels comma-separated channel IDs answered without mention |
| `mattermost.require_mention` | bool | `true` | require @mention to respond in channels |

### `max_concurrent_sessions`

| Path | Type | Default | Notes |
|---|---|---|---|
| `max_concurrent_sessions` | null | `null` | Global active chat session cap across CLI, TUI/dashboard, and messaging. None/0 = unbounded. |

### `max_live_sessions`

| Path | Type | Default | Notes |
|---|---|---|---|
| `max_live_sessions` | int | `16` | Soft LRU cap on in-memory TUI/desktop/dashboard sessions. Above it the gateway evicts the least-recently-active DETACHED sessions (no live client); reopening re-resumes from disk. 0/null disables. |

### `mcp`

| Path | Type | Default | Notes |
|---|---|---|---|
| `mcp` | section | `{}` | MCP runtime behavior (distinct from mcp_servers: definitions and auxiliary.mcp). |
| `mcp.auto_reload_on_config_change` | bool | `true` | MCP runtime behavior (distinct from mcp_servers: definitions and auxiliary.mcp). Auto-reload MCP connections when config.yaml's mcp_servers changes (CLI watcher). Every reload rebuilds the tool surface and INVALIDATES the provider prompt cache (next message re-sends the full prefix) — costly on long-context models. When false the watcher still detects the change and prints /reload mcp guidance. |
| `mcp.discovery_concurrency` | int | `4` | Max MCP servers connected (and their stdio child trees spawned) at once per discovery pass — at boot, on /reload mcp and on the config watcher's reconcile. Unbounded, a config with N servers spawns N process trees in the same instant (RAM/CPU spike, 429 fan-out on multi-profile fleets). 0 = unlimited. |

### `mcp_discovery_timeout`

| Path | Type | Default | Notes |
|---|---|---|---|
| `mcp_discovery_timeout` | float | `1.5` | Seconds the first agent build waits for background MCP discovery before snapshotting its tool list. Returns the instant discovery completes (no MCP servers → ~0s); the bound only bites when a server is still connecting. Turn-1 latency knob only: a server that misses it is picked up by the between-turns refresh (agent/turn_context.py), so keep it small — a dead server adds this much to first-response latency. |

### `mcp_single_query_discovery_timeout`

| Path | Type | Default | Notes |
|---|---|---|---|
| `mcp_single_query_discovery_timeout` | float | `15.0` | Same bound for single-query mode (``hermes -q/-z``). With only ONE turn there is no between-turns refresh, so a server that misses the window is invisible for the whole session; the larger bound lets slow cold-start servers (npx, uvx, remote HTTP) land. Reachable servers still only wait their real handshake time. |

### `memory`

| Path | Type | Default | Notes |
|---|---|---|---|
| `memory` | section | `{}` | Persistent memory — bounded curated memory injected into the system prompt |
| `memory.memory_char_limit` | int | `2200` | ~800 tokens at 2.75 chars/token |
| `memory.memory_enabled` | bool | `true` | Persistent memory — bounded curated memory injected into the system prompt |
| `memory.nudge_interval` | int | `10` | ~800 tokens at 2.75 chars/token ~500 tokens at 2.75 chars/token Periodic built-in memory review; 0 when an external provider auto-extracts. |
| `memory.prefetch_spill_enabled` | bool | `false` | External recall opt-in to hooks.output_spill. |
| `memory.provider` | str | ```` | One catalog-installed external provider (honcho, hindsight, supermemory, mem0, openviking, holographic). Empty = built-in only. |
| `memory.user_char_limit` | int | `1375` | ~800 tokens at 2.75 chars/token ~500 tokens at 2.75 chars/token |
| `memory.user_profile_enabled` | bool | `true` | — |
| `memory.write_approval` | bool | `false` | External recall opt-in to hooks.output_spill. Approval gate for memory writes on BOTH foreground turns and the background review fork. true = foreground writes prompt inline; background writes are staged (/memory pending\|approve <id>\|reject <id>). To disable memory: memory_enabled. |

### `moa`

| Path | Type | Default | Notes |
|---|---|---|---|
| `moa` | section | `{}` | Mixture of Agents — named presets used by /moa. A preset is an execution mode around the main model, not a model itself: references + aggregator synthesize private guidance before each main-model iteration. |
| `moa.active_preset` | str | ```` | — |
| `moa.default_preset` | str | ``default`` | — |
| `moa.presets` | section | `{}` | — |
| `moa.presets.default` | section | `{}` | — |
| `moa.presets.default.aggregator` | section | `{}` | — |
| `moa.presets.default.aggregator.model` | str | ``anthropic/claude-opus-4.8`` | — |
| `moa.presets.default.aggregator.provider` | str | ``openrouter`` | — |
| `moa.presets.default.enabled` | bool | `true` | — |
| `moa.presets.default.reference_models` | list | `[{`provider`: `openai-codex`, `model`: `gpt-6.1-sol`}, {`provider`: `openrouter`, `mode...` | — |
| `moa.privacy_filter` | str | ```` | PII/credential redaction of advisor outputs: "" off \| "display" (UI reference blocks + traces only; aggregator sees raw) \| "full" (also the aggregator prompt). Advisors can echo PII from the conversation (emails, formatted phone numbers) and credential shapes into reference blocks, traces, and the aggregator prompt. Modes ('' = off, the default): "display" — redact user-visible surfaces only (reference blocks shown in the UI + saved MoA trace records); the aggregator still sees raw advisor text. "full" — additionally redact the advisor text injected into the aggregator prompt (issue #59959). |
| `moa.save_traces` | bool | `false` | Write each MoA turn (reference + aggregator exact input/output/usage) as JSONL to <hermes_home>/moa-traces/<session_id>.jsonl (or trace_dir) for auditing. |
| `moa.trace_dir` | str | ```` | — |

### `model`

| Path | Type | Default | Notes |
|---|---|---|---|
| `model` | str | ```` | — |

### `model_catalog`

| Path | Type | Default | Notes |
|---|---|---|---|
| `model_catalog` | section | `{}` | Remote model-catalog manifest: curated OpenRouter / Nous Portal model lists fetched from this URL (falls back to the in-repo snapshot on network failure), so picker lists update without a release. The default URL mirrors the docs-site deploy; the docs and raw GitHub copies follow it. |
| `model_catalog.enabled` | bool | `true` | — |
| `model_catalog.providers` | dict | `{}` | Per-provider override URLs for self-hosted curation lists using the same schema, e.g. providers: {openrouter: {url: https://example.com/my-curation.json}}. |
| `model_catalog.ttl_minutes` | int | `20` | Disk cache TTL in minutes. A /model open on an older cache sends one conditional request (If-None-Match); nothing refreshes on a timer. Network failures silently use the stale cache. Legacy `ttl_hours` is honoured if set. |
| `model_catalog.url` | str | ``https://hermes-assets.nousresearch.com/api/model-catalog.json`` | — |

### `model_overrides`

| Path | Type | Default | Notes |
|---|---|---|---|
| `model_overrides` | dict | `{}` | Per-model metadata overrides. Fields: context_window, supports_tools, supports_vision, supports_reasoning, model_family. <provider>.<model_id> wins over models.dev/OpenRouter/hardcoded defaults for the fields it sets (chain order in agent/model_metadata.py). <provider>._default and top-level _default fill gaps ONLY for models the catalog does not know, so they never clamp known models. Unknown ids start from safe defaults (200K context, tools on) and get patched; supports_vision / supports_reasoning stay UNKNOWN (fail-open) unless the override sets them — a context_window-only entry must not turn into "text-only" and hide vision_analyze / reasoning controls (#112649). Provider keys: Hermes or models.dev id; model ids match case-insensitively. Example: {"custom:my-local-vllm": {"my-llava-model": {"context_window": 8192}}} Semantics: 1. NOTE: an explicit model.context_length (global) and a custom_providers per-model context_length are user settings at other layers and are consulted in the resolution chain order documented in agent/model_metadata.py. 2. See #84482, #8731. |

### `models_dev`

| Path | Type | Default | Notes |
|---|---|---|---|
| `models_dev` | section | `{}` | models.dev registry (context windows, capabilities, pricing, modalities): fetched on startup, served from cache, refreshed by a background daemon with ETag conditional GET. Override `url` to point at a mirror (e.g. behind a corporate proxy). |
| `models_dev.url` | str | ```` | empty = default https://models.dev/api.json |

### `monitoring`

| Path | Type | Default | Notes |
|---|---|---|---|
| `monitoring` | section | `{}` | Gateway monitoring: service health + redacted operational diagnostics exported over OTLP to an operator endpoint (OTEL Collector, DataDog, ...). Content-free by construction: no prompts, messages, tool args/results, session history, usage analytics, audit logs, or trajectories. Nothing is collected or sent until enabled with an endpoint. |
| `monitoring.export` | section | `{}` | OTLP destination. headers_env maps header names to ENVIRONMENT VARIABLE NAMES (never secret values); values are read from the environment at export time. |
| `monitoring.export.otlp` | section | `{}` | OTLP destination. headers_env maps header names to ENVIRONMENT VARIABLE NAMES (never secret values); values are read from the environment at export time. |
| `monitoring.export.otlp.enabled` | bool | `false` | OTLP destination. headers_env maps header names to ENVIRONMENT VARIABLE NAMES (never secret values); values are read from the environment at export time. |
| `monitoring.export.otlp.endpoint` | str | ```` | OTLP destination. headers_env maps header names to ENVIRONMENT VARIABLE NAMES (never secret values); values are read from the environment at export time. |
| `monitoring.export.otlp.headers_env` | dict | `{}` | OTLP destination. headers_env maps header names to ENVIRONMENT VARIABLE NAMES (never secret values); values are read from the environment at export time. |
| `monitoring.gateway_health_export` | section | `{}` | Gateway health & diagnostics export. |
| `monitoring.gateway_health_export.diagnostic_events_enabled` | bool | `true` | — |
| `monitoring.gateway_health_export.enabled` | bool | `false` | Gateway health & diagnostics export. |
| `monitoring.gateway_health_export.export_interval_seconds` | int | `60` | — |
| `monitoring.gateway_health_export.logs_export_interval_seconds` | int | `5` | — |
| `monitoring.gateway_health_export.metrics_enabled` | bool | `true` | — |
| `monitoring.gateway_health_export.resource_attributes` | section | `{}` | — |
| `monitoring.gateway_health_export.resource_attributes.deployment.environment.name` | str | ``production`` | — |
| `monitoring.gateway_health_export.resource_attributes.service.name` | str | ``hermes-gateway`` | — |
| `monitoring.gateway_health_export.warning_error_events_enabled` | bool | `true` | — |
| `monitoring.install_id` | str | ```` | Stable install identifier on exported signals so operators can tell instances apart. "" = mint a fresh UUID on first use; clear it to rotate. Carries no account identity. |

### `network`

| Path | Type | Default | Notes |
|---|---|---|---|
| `network` | section | `{}` | — |
| `network.force_ipv4` | bool | `false` | Force IPv4. With broken/unreachable IPv6, Python tries AAAA first and hangs for the full TCP timeout before falling back. True skips IPv6 entirely. |

### `nous`

| Path | Type | Default | Notes |
|---|---|---|---|
| `nous` | section | `{}` | — |
| `nous.anthropic_wire` | str | ``chat`` | anthropic_wire: which Portal route carries anthropic/* models. "chat" = /v1/chat/completions (default for now); "native" = /v1/messages, the Anthropic Messages wire (signed thinking passthrough, native cache_control scopes); "auto" = start on chat and, per session, switch to native from the first response when the Portal upstream serving the model is one where native is known clean. Native is the better wire but on the OpenRouter-served path it re-writes the previous turn's cache on 14-20% of consecutive calls in concurrent tool loops (measured 2026-09-06; NousResearch/api#227), so chat is the default until that is fixed. |
| `nous.guest` | bool | `true` | Nous free tier: with no other provider configured, Hermes sets up a free Nous identity on first use (inference on nous/welcome + connectors) and offers `/login` (terminal: `hermes auth upgrade`) to sign in. false turns the free tier off entirely: nothing is set up and nothing is used. |
| `nous.keepalive_interval_seconds` | int | `900` | Upper bound (seconds) on the Nous auth keepalive tick, which derives from the server-issued credential lifetime (raising above it has no effect). 0 disables the keepalive thread. |

### `onboarding`

| Path | Type | Default | Notes |
|---|---|---|---|
| `onboarding` | section | `{}` | — |
| `onboarding.profile_build` | str | ``ask`` | first-ever message: ask = offer; off = plain intro only |
| `onboarding.run` | null | `null` | first-ever message: ask = offer; off = plain intro only Desktop first run, root profile only (onboarding_run.py): None = fresh install; true = next launch; false = done |
| `onboarding.seen` | dict | `{}` | — |
| `onboarding.step` | null | `null` | preferences \| model after explicit guide start; None preserves remote eligibility |

### `openrouter`

| Path | Type | Default | Notes |
|---|---|---|---|
| `openrouter` | section | `{}` | OpenRouter settings. response_cache: X-OpenRouter-Cache header — identical requests return cached responses at zero billing; independent of Anthropic prompt caching. response_cache_ttl: seconds (1-86400), only used when response_cache is on. min_coding_score (0.0-1.0): pareto-code router knob, applied only when model.model is "openrouter/pareto-code"; higher = stronger/pricier coders, 0.65 = mid-tier, "" = let OpenRouter pick the strongest. Docs: openrouter.ai/docs/guides/routing/routers/pareto-router |
| `openrouter.min_coding_score` | float | `0.65` | OpenRouter settings. response_cache: X-OpenRouter-Cache header — identical requests return cached responses at zero billing; independent of Anthropic prompt caching. response_cache_ttl: seconds (1-86400), only used when response_cache is on. min_coding_score (0.0-1.0): pareto-code router knob, applied only when model.model is "openrouter/pareto-code"; higher = stronger/pricier coders, 0.65 = mid-tier, "" = let OpenRouter pick the strongest. Docs: openrouter.ai/docs/guides/routing/routers/pareto-router |
| `openrouter.response_cache` | bool | `true` | OpenRouter settings. response_cache: X-OpenRouter-Cache header — identical requests return cached responses at zero billing; independent of Anthropic prompt caching. response_cache_ttl: seconds (1-86400), only used when response_cache is on. min_coding_score (0.0-1.0): pareto-code router knob, applied only when model.model is "openrouter/pareto-code"; higher = stronger/pricier coders, 0.65 = mid-tier, "" = let OpenRouter pick the strongest. Docs: openrouter.ai/docs/guides/routing/routers/pareto-router |
| `openrouter.response_cache_ttl` | int | `300` | OpenRouter settings. response_cache: X-OpenRouter-Cache header — identical requests return cached responses at zero billing; independent of Anthropic prompt caching. response_cache_ttl: seconds (1-86400), only used when response_cache is on. min_coding_score (0.0-1.0): pareto-code router knob, applied only when model.model is "openrouter/pareto-code"; higher = stronger/pricier coders, 0.65 = mid-tier, "" = let OpenRouter pick the strongest. Docs: openrouter.ai/docs/guides/routing/routers/pareto-router |

### `paste_collapse_char_threshold`

| Path | Type | Default | Notes |
|---|---|---|---|
| `paste_collapse_char_threshold` | int | `2000` | — |

### `paste_collapse_threshold`

| Path | Type | Default | Notes |
|---|---|---|---|
| `paste_collapse_threshold` | int | `5` | Paste collapse thresholds (TUI + CLI); 0 disables each. threshold: bracketed pastes with this many newlines collapse to a file reference. fallback: same test for terminals without bracketed paste, gated by chars/newlines-added heuristics. char_threshold: single-line pastes this long collapse too. |

### `paste_collapse_threshold_fallback`

| Path | Type | Default | Notes |
|---|---|---|---|
| `paste_collapse_threshold_fallback` | int | `5` | — |

### `personalities`

| Path | Type | Default | Notes |
|---|---|---|---|
| `personalities` | dict | `{}` | Custom personalities: {"name": "system prompt"} or {"name": {"description", "system_prompt", "tone", "style"}}. |

### `platform_hints`

| Path | Type | Default | Notes |
|---|---|---|---|
| `platform_hints` | dict | `{}` | Per-platform system-prompt hint overrides, keyed by platform name (whatsapp, slack, telegram, ...). Value: {"append": text} keeps the built-in hint and appends; {"replace": text} substitutes it; a bare string is shorthand for append. `replace` wins over `append` if both are given. |

### `plugins`

| Path | Type | Default | Notes |
|---|---|---|---|
| `plugins` | section | `{}` | Plugin system. `enabled`/`disabled` (`hermes plugins enable\|disable`) and `disabled_by_update` (pm.plugin_eviction: plugins an update turned off, retried by later updates) are omitted so an empty default never clobbers a user's lists. |
| `plugins.auto_apply` | bool | `true` | Unattended apply, on by default (off: `hermes plugins auto-update off` / Desktop's Plugins tab). Same scan/consent pipeline as the manual update; anything needing consent is skipped. |
| `plugins.auto_update_check_hours` | int | `24` | Plugin update-check cadence, hours (gateway tick; 0 disables checks AND auto_apply below). Updates found are applied by auto_apply; `hermes plugins update <name>` applies one now (catalog and tracked git plugins, scan-gated by that same pipeline). |
| `plugins.clone_timeout_seconds` | int | `300` | Deadline (seconds) for one plugin Git clone, fetch or checkout (capped at 1h). |
| `plugins.hook_callback_timeout` | int | `30` | Wall-clock cap (seconds) for one in-process Python plugin hook callback; shell hooks keep their own per-entry `timeout`. 0 = no cap (sync call on agent thread). Max 600. |
| `plugins.host` | section | `{}` | — |
| `plugins.host.launcher` | list | `[]` | argv prefix the plugin host runs under, e.g. a sandbox runner. [] = plain subprocess. |
| `plugins.isolation` | str | ``in_process`` | Where third-party Python plugins run. in_process: imported into Hermes (default). host: one plugin-host process per profile runs them and they reach Hermes only through ctx (a crashing or hanging plugin takes down its host, which restarts; Hermes keeps running). Bundled plugins stay in-process; `hermes plugins validate` says whether a plugin can run in the host. |
| `plugins.load_timeout_seconds` | int | `10` | Deadline (seconds) for one plugin's import + register() at load. A plugin that overruns it is skipped with the reason "load timed out" and the rest keep loading; the stuck worker thread is abandoned. 0 = no deadline (load inline). Max 600. |
| `plugins.mcp_tools` | dict | `{}` | per-server include/exclude overrides for plugin MCP servers |

### `prefill_messages_file`

| Path | Type | Default | Notes |
|---|---|---|---|
| `prefill_messages_file` | str | ```` | Ephemeral prefill messages file — JSON list of {role, content} dicts injected at the start of every API call for few-shot priming. Never saved to sessions/logs/trajectories. |

### `privacy`

| Path | Type | Default | Notes |
|---|---|---|---|
| `privacy` | section | `{}` | — |
| `privacy.redact_pii` | bool | `false` | hash user IDs and strip phone numbers from LLM context |

### `prompt_caching`

| Path | Type | Default | Notes |
|---|---|---|---|
| `prompt_caching` | section | `{}` | Anthropic prompt caching (Claude via OpenRouter or native API). cache_ttl: "auto" (default) \| "5m" \| "1h" (auto = 1h for human-paced sessions — cli/tui/desktop/messaging — and 5m for subagent, cron, oneshot, webhook, kanban, api_server, tool, batch, curator); falsy ("off", null, ...) disables caching. route_ttl_ceilings {<provider>: "5m"\|"1h"} overrides a profile's prompt_cache_max_ttl. |
| `prompt_caching.cache_ttl` | str | ``auto`` | Anthropic prompt caching (Claude via OpenRouter or native API). cache_ttl: "auto" (default) \| "5m" \| "1h" (auto = 1h for human-paced sessions — cli/tui/desktop/messaging — and 5m for subagent, cron, oneshot, webhook, kanban, api_server, tool, batch, curator); falsy ("off", null, ...) disables caching. route_ttl_ceilings {<provider>: "5m"\|"1h"} overrides a profile's prompt_cache_max_ttl. |
| `prompt_caching.route_ttl_ceilings` | dict | `{}` | Anthropic prompt caching (Claude via OpenRouter or native API). cache_ttl: "auto" (default) \| "5m" \| "1h" (auto = 1h for human-paced sessions — cli/tui/desktop/messaging — and 5m for subagent, cron, oneshot, webhook, kanban, api_server, tool, batch, curator); falsy ("off", null, ...) disables caching. route_ttl_ceilings {<provider>: "5m"\|"1h"} overrides a profile's prompt_cache_max_ttl. |

### `providers`

| Path | Type | Default | Notes |
|---|---|---|---|
| `providers` | dict | `{}` | — |

### `proxy`

| Path | Type | Default | Notes |
|---|---|---|---|
| `proxy` | section | `{}` | Egress credential-injection proxy (iron-proxy) for remote terminal sandboxes (Docker today): the sandbox sees opaque tokens and iron-proxy swaps in real credentials at egress, so a compromised sandbox leaks only tokens that work behind the trusted proxy. Configure with `hermes egress setup`. |
| `proxy.allow_env_fallback` | bool | `false` | With credential_source bitwarden, a missing BWS token/project_id or an empty fetch makes the daemon raise. True silently falls back to host env (useful mid-migration). A leftover fail_on_uncovered_providers key is ignored. |
| `proxy.auto_install` | bool | `true` | Auto-download the pinned binary into ~/.hermes/bin/; False = iron-proxy on PATH. |
| `proxy.credential_source` | str | ``env`` | Upstream secret source: env = process env; bitwarden = refetch via `bws secret list` on each proxy restart (requires secrets.bitwarden.enabled). |
| `proxy.enabled` | bool | `false` | When false, nothing starts, no docker mounts, no binary installs. |
| `proxy.enforce_on_docker` | bool | `true` | True: the Docker backend refuses to start a sandbox if the proxy is enabled but not running. False: fall back to direct outbound with real credentials. |
| `proxy.extra_allowed_hosts` | list | `[]` | Extra allowed upstream hosts beyond the bundled major-provider defaults; wildcards (`*.foo.com`) supported. |
| `proxy.tunnel_port` | int | `9090` | When false, nothing starts, no docker mounts, no binary installs. Tunnel listener port; sandboxes get HTTPS_PROXY=http://<host>:<port>. |
| `proxy.upstream_deny_cidrs` | null | `null` | SSRF deny list. None/empty = loopback, link-local (incl. 169.254.169.254 metadata), RFC1918. Explicit [] opts out (only for hermetic loopback tests). |

### `quick_commands`

| Path | Type | Default | Notes |
|---|---|---|---|
| `quick_commands` | dict | `{}` | User-defined quick commands that bypass the agent loop (type: exec only). |

### `runtime`

| Path | Type | Default | Notes |
|---|---|---|---|
| `runtime` | section | `{}` | Server-process fd soft limit, glibc arena cap and emergency disk reserve; 0/false/null = off. |
| `runtime.disk_reserve_mb` | int | `16` | — |
| `runtime.malloc_arena_max` | int | `4` | — |
| `runtime.nofile_soft_limit` | int | `4096` | — |

### `secrets`

| Path | Type | Default | Notes |
|---|---|---|---|
| `secrets` | section | `{}` | — |
| `secrets.bitwarden` | section | `{}` | Optional ordering of enabled sources (e.g. [onepassword, bitwarden]); default registration order. Mapped sources (explicit VAR→ref) always beat bulk sources (BSM project dumps); first claim on a var wins, later ones warn. "sources": [], |
| `secrets.bitwarden.access_token_env` | str | ``BWS_ACCESS_TOKEN`` | When false, BSM is never contacted and bws is never auto-installed. Env var holding the machine-account token — the one bootstrap secret; lives in ~/.hermes/.env (or the shell), never in config.yaml. |
| `secrets.bitwarden.auto_install` | bool | `true` | Auto-download bws into ~/.hermes/bin/ on first use; False = bws must be on PATH. |
| `secrets.bitwarden.cache_ttl_seconds` | int | `300` | UUID of the BSM project to sync from. Seconds to reuse a fresh disk/memory cache entry before contacting Bitwarden again. 0 disables fresh-cache reuse. |
| `secrets.bitwarden.enabled` | bool | `false` | When false, BSM is never contacted and bws is never auto-installed. |
| `secrets.bitwarden.encrypted_cache` | section | `{}` | Last-good fallback for NETWORK/TIMEOUT outages: AES-GCM cache under ~/.hermes/cache/, reused up to max_stale_seconds. Auth failures never fall back. |
| `secrets.bitwarden.encrypted_cache.enabled` | bool | `false` | Last-good fallback for NETWORK/TIMEOUT outages: AES-GCM cache under ~/.hermes/cache/, reused up to max_stale_seconds. Auth failures never fall back. |
| `secrets.bitwarden.encrypted_cache.max_stale_seconds` | int | `0` | Last-good fallback for NETWORK/TIMEOUT outages: AES-GCM cache under ~/.hermes/cache/, reused up to max_stale_seconds. Auth failures never fall back. |
| `secrets.bitwarden.override_existing` | bool | `true` | BSM values overwrite existing env vars, so rotating in Bitwarden takes effect without clearing the matching .env line. |
| `secrets.bitwarden.project_id` | str | ```` | UUID of the BSM project to sync from. |
| `secrets.bitwarden.server_url` | str | ```` | Passed to bws as BWS_SERVER_URL. Empty = US Cloud (bws default); https://vault.bitwarden.eu for EU; your own URL for self-hosted. |
| `secrets.onepassword` | section | `{}` | — |
| `secrets.onepassword.account` | str | ```` | When false, the op CLI is never invoked. env-var name → op://vault/item/field; each resolved with one `op read`. Account shorthand / sign-in address for `op read --account`; empty = default. |
| `secrets.onepassword.binary_path` | str | ```` | Absolute path to op, used verbatim (avoids trusting PATH). Empty = PATH. |
| `secrets.onepassword.cache_ttl_seconds` | int | `300` | Seconds to cache values in-process and on disk; 0 disables BOTH layers. |
| `secrets.onepassword.enabled` | bool | `false` | When false, the op CLI is never invoked. |
| `secrets.onepassword.env` | dict | `{}` | When false, the op CLI is never invoked. env-var name → op://vault/item/field; each resolved with one `op read`. |
| `secrets.onepassword.override_existing` | bool | `true` | Overwrite existing env vars so rotation takes effect; False lets .env win. |
| `secrets.onepassword.service_account_token_env` | str | ``OP_SERVICE_ACCOUNT_TOKEN`` | Env var holding a service-account token for headless auth (exported to op as OP_SERVICE_ACCOUNT_TOKEN). Unset = interactive/desktop op session. |

### `security`

| Path | Type | Default | Notes |
|---|---|---|---|
| `security` | section | `{}` | Security: URL/private-network guards, redaction and approval presentation. |
| `security.acked_advisories` | list | `[]` | IDs of supply-chain advisories the user has read and acted on; acked ones stop the startup banner. Add via `hermes doctor --ack <id>`; remove by editing the list. Catalog: hermes_cli/security_advisories.py. |
| `security.allow_data_training_tiers_noninteractive` | bool | `false` | false: E.164 numbers shown in replies/chat only, never other secrets Ack for unattended model overrides on a vendor-trains-on-prompts tier (startup still warns). |
| `security.allow_lazy_installs` | bool | `true` | Lazy-install opt-in backend packages from PyPI when a backend that needs them is first enabled (e.g. `elevenlabs`). False = explicit pip installs only (air-gapped setups). |
| `security.allow_private_urls` | bool | `false` | Security: URL/private-network guards, redaction and approval presentation. private IPs for web/vision/media + cloud/CDP browsers; not local/sidecar Chromium |
| `security.approval` | section | `{}` | Human-approval presentation transport. "builtin" = CLI/TUI/gateway/ACP surfaces; a plugin transport is used only when named explicitly. Transport timeout/error/invalid response DENIES unless transport_fallback is "builtin". Presentation only: plugins cannot detect, suppress, or auto-approve commands outside a correlated human response. |
| `security.approval.transport` | str | ``builtin`` | Human-approval presentation transport. "builtin" = CLI/TUI/gateway/ACP surfaces; a plugin transport is used only when named explicitly. Transport timeout/error/invalid response DENIES unless transport_fallback is "builtin". Presentation only: plugins cannot detect, suppress, or auto-approve commands outside a correlated human response. |
| `security.approval.transport_fallback` | str | ``deny`` | Human-approval presentation transport. "builtin" = CLI/TUI/gateway/ACP surfaces; a plugin transport is used only when named explicitly. Transport timeout/error/invalid response DENIES unless transport_fallback is "builtin". Presentation only: plugins cannot detect, suppress, or auto-approve commands outside a correlated human response. |
| `security.fake_ip_ranges` | list | `[]` | Security: URL/private-network guards, redaction and approval presentation. private IPs for web/vision/media + cloud/CDP browsers; not local/sidecar Chromium CIDR blocks a local TUN proxy answers DNS with (Mihomo/Clash fake-ip, Surge enhanced). Answers inside these blocks are the proxy's sentinels, not internal hosts, so the guard dials them instead of rejecting them as private. Empty = normal private-address verdict. |
| `security.protected_instruction_extra_patterns` | list | `[]` | — |
| `security.protected_instruction_files` | bool | `true` | Writes to agent-instruction files (AGENTS.md/CLAUDE.md/SOUL.md/.cursorrules, project-local .hermes config) always need human approval, even under yolo. Extra patterns are fnmatch globs on the basename (e.g. "*.mdc"). |
| `security.redact_phone_numbers` | bool | `true` | false: E.164 numbers shown in replies/chat only, never other secrets |
| `security.redact_secrets` | bool | `true` | — |
| `security.require_https_downloads` | bool | `false` | True: PM refuses a plain-http npm mirror, even pinned |
| `security.website_blocklist` | section | `{}` | — |
| `security.website_blocklist.domains` | list | `[]` | — |
| `security.website_blocklist.enabled` | bool | `false` | — |
| `security.website_blocklist.shared_files` | list | `[]` | — |

### `session`

| Path | Type | Default | Notes |
|---|---|---|---|
| `session` | section | `{}` | — |
| `session.terminal_continue` | bool | `true` | — |

### `sessions`

| Path | Type | Default | Notes |
|---|---|---|---|
| `sessions` | section | `{}` | Automatic cleanup of ~/.hermes/state.db, which otherwise grows without bound and slows FTS5 inserts, /resume listing, and insights queries. |
| `sessions.auto_archive` | bool | `false` | Auto-archive (soft-hide, never delete) sessions with no activity for auto_archive_days, once per min_interval_hours. Pinned sessions are exempt. |
| `sessions.auto_archive_days` | int | `3` | Idle days before auto-archive hides a session (only when auto_archive is true). |
| `sessions.auto_prune` | bool | `false` | Prune ENDED sessions inactive for retention_days (activity = freshest of live activity / latest message / creation) about once per min_interval_hours at CLI/gateway/cron startup. Open, pinned, or mid-turn sessions are never deleted; stale automation sessions whose process died are *closed*, then get a full retention window before removal. Off by default (deleting history is opt-in). While the user's config.yaml has no auto_prune key, every surface asks once the disk holding state.db runs low (hermes_cli/prune_advisor.py); either answer writes the key and ends the question. |
| `sessions.fts_optimize_notice` | str | ``advise`` | Notice about the compact FTS layout (reclaims ~60%+ of state.db). OPT-IN: legacy indexes stay until `hermes sessions optimize-storage` runs, since the rebuild is disk-heavy on large DBs. advise = `hermes update` prints a one-line notice with reclaimable size when a legacy index is detected (a later layout change gets a rebuild notice without a size estimate); require = the same notices worded as REQUIRED (tooling may gate on it); off = none. |
| `sessions.max_export_messages` | int | `20000` | Max active messages per session for in-memory export (`hermes sessions export`); checked per session, so full-DB backups of small sessions work. |
| `sessions.max_resume_messages` | int | `20000` | Transcript guards (a runaway 100k+ row session can exhaust memory when materialized at once; 0 disables). Max active messages (across the compression lineage) for interactive resume. |
| `sessions.min_interval_hours` | int | `24` | Minimum hours between auto-maintenance runs (tracked in state.db state_meta, shared across processes). |
| `sessions.min_vacuum_interval_days` | int | `30` | Minimum days between VACUUM rewrites; pruning keeps its normal cadence. |
| `sessions.orphan_end_grace_s` | float | `300.0` | Seconds before a local session with no viewer is ended (resumable) once its turn settles; 0 = never; after a restart also >= 6h idle. Unset: dashboard.ws_orphan_reap_grace_s: 0 / startup_orphan_sweep: false opt out. |
| `sessions.retention_days` | int | `90` | Inactive days of ended-session history to keep (= `hermes sessions prune`). |
| `sessions.search_slow_ms` | int | `1000` | Slow session-search threshold (ms): searches at/above it log one INFO line with the routing path (fts5 / trigram / like_scan). 0 logs every search. Bridged to HERMES_SEARCH_SLOW_MS. |
| `sessions.show_subagents` | bool | `false` | List delegate_task subagent runs in session lists (desktop sidebar, dashboard, session.list), nested under their parent. Off by default: they are machinery, not conversations. |
| `sessions.vacuum_after_prune` | bool | `true` | VACUUM after a prune that deleted rows (SQLite never reclaims disk on DELETE, #54189). It blocks writes (~seconds per 100MB): only at startup, only when ≥1 session went AND freelist/page_count > 25%. |

### `skills`

| Path | Type | Default | Notes |
|---|---|---|---|
| `skills` | section | `{}` | Skills — external skill directories shared across tools/agents. Paths are expanded (~, ${VAR}) and resolved; read-only — creation goes to ~/.hermes/skills/ unless create_dir redirects it. |
| `skills.auto_load` | list | `[]` | Skill names pinned as fully loaded in every new session (CLI, TUI, gateway, cron, API). Resolved once when the agent's prompt is first built; missing/disabled names warn and skip; HERMES_IGNORE_RULES suppresses the list like the other auto-injected context. |
| `skills.create_dir` | str | ```` | e.g. ["~/.agents/skills", "/shared/team-skills"] skill-index description chars (60..1024); wider routes better, costs tokens Where skill_manage-created skills go (empty = profile-local dir). When set, new skills land here AND agent-facing instructions name this path; expanded (~, ${VAR}), relative to HERMES_HOME. |
| `skills.external_dirs` | list | `[]` | e.g. ["~/.agents/skills", "/shared/team-skills"] |
| `skills.guard_agent_created` | bool | `false` | seconds per !`cmd` snippet Security-scan skills the agent writes via skill_manage. Off: the agent can run the same code via terminal() ungated, so it mostly blocks prose with risky keywords. On: a dangerous verdict is a tool error the agent can retry. Hub installs are always scanned. |
| `skills.index_desc_limit` | int | `60` | e.g. ["~/.agents/skills", "/shared/team-skills"] skill-index description chars (60..1024); wider routes better, costs tokens |
| `skills.inline_shell` | bool | `false` | Pre-execute !`cmd` snippets in SKILL.md, inlining stdout (dates, git state...). Off: host-unapproved skill-author code; community hub installs never auto-execute (#63307). |
| `skills.inline_shell_timeout` | int | `10` | seconds per !`cmd` snippet |
| `skills.ledger` | bool | `true` | Audit ledger: every skill mutation appends to ~/.hermes/skills/.curator_ledger.jsonl with before/after hashes (blobs under ~/.hermes/.curator_backups/blobs/); powers `hermes curator ledger` / `rollback <entry-id>`. Never a gate — failures can't block. See #79686. |
| `skills.ledger_max_bytes` | int | `5242880` | Size cap for that ledger: once the file grows past this, the next append rewrites it through the unchanged-file dedup and, if still over, drops the oldest entries (0 = keep the ledger append-only forever, the previous behaviour). |
| `skills.project_discovery` | bool | `true` | In a git checkout, <root>/.hermes/skills/ and <root>/.agents/skills/ load as the highest-precedence tier — ONLY if the root is in trusted_project_dirs. false = no scan, no untrusted-skills notice. |
| `skills.template_vars` | bool | `true` | Substitute ${HERMES_SKILL_DIR} / ${HERMES_SESSION_ID} in SKILL.md content. |
| `skills.tier1_advisory` | bool | `true` | Advisory NVIDIA SkillEvaluator Tier 1 scan on `hermes skills install` (alongside the enforcing built-in guard), only if `skillevaluator` is on PATH (uv tool install "skillevaluator @ git+https://github.com/NVIDIA/SkillEvaluator.git"). Informational, never blocking; secrets-class findings shown red. No-op without it. |
| `skills.trusted_project_dirs` | list | `[]` | Trusted project roots; managed by `hermes skills trust` / `untrust`. |
| `skills.write_approval` | bool | `false` | Approval gate for skill_manage mutations on BOTH foreground turns and the background review fork. true = ALWAYS stage (SKILL.md too large for an inline prompt): /skills pending, /skills diff <id>, /skills approve\|reject <id>. |

### `slack`

| Path | Type | Default | Notes |
|---|---|---|---|
| `slack` | section | `{}` | — |
| `slack.allowed_channels` | str | ```` | require @mention to respond in channels comma-separated channel IDs answered without mention if set, ONLY respond in these channel IDs (whitelist) |
| `slack.channel_prompts` | dict | `{}` | require @mention in thread replies too per-channel ephemeral system prompts |
| `slack.free_response_channels` | str | ```` | require @mention to respond in channels comma-separated channel IDs answered without mention |
| `slack.ignore_other_user_mentions` | bool | `false` | require @mention to respond in channels comma-separated channel IDs answered without mention if set, ONLY respond in these channel IDs (whitelist) channel IDs where @mention is ALWAYS required Ignore messages whose first token @mentions another user unless the bot is also mentioned. Env: SLACK_IGNORE_OTHER_USER_MENTIONS. |
| `slack.require_mention` | bool | `true` | require @mention to respond in channels |
| `slack.require_mention_channels` | str | ```` | require @mention to respond in channels comma-separated channel IDs answered without mention if set, ONLY respond in these channel IDs (whitelist) channel IDs where @mention is ALWAYS required |
| `slack.thread_require_mention` | bool | `false` | require @mention in thread replies too |

### `streaming`

| Path | Type | Default | Notes |
|---|---|---|---|
| `streaming` | section | `{}` | Real-time token streaming to messaging platforms (gateway; restart after enabling). Off by default: costs extra edit/draft API calls per response. |
| `streaming.buffer_threshold` | int | `24` | Flush the buffer once this many chars accumulate, so short replies feel instant. |
| `streaming.cursor` | str | `` ▉`` | Cursor glyph appended to the in-progress message. |
| `streaming.edit_interval` | float | `0.8` | Minimum seconds between progressive edits (Telegram's ~1 edit/s flood envelope). |
| `streaming.enabled` | bool | `false` | When false, each response is delivered as one final message. |
| `streaming.fresh_final_after_seconds` | float | `0.0` | Cursor glyph appended to the in-progress message. Telegram only: when >0, if the preview was visible at least this many seconds the final edit is sent as a fresh message so the timestamp reflects completion. |
| `streaming.transport` | str | ``auto`` | When false, each response is delivered as one final message. auto = native drafts where supported (Telegram DMs, Bot API 9.5+), edits elsewhere (Discord, Slack, Matrix, Telegram groups); draft = drafts with edit fallback; edit = progressive editMessageText only; off = disabled. |

### `stt`

| Path | Type | Default | Notes |
|---|---|---|---|
| `stt` | section | `{}` | — |
| `stt.cloud_trim_keep_ms` | int | `300` | quieter than this counts as silence how much of each pause survives (natural pacing) |
| `stt.cloud_trim_silence` | bool | `true` | live partial text while speaking (openai/xai/elevenlabs); failure = file path Pre-upload ffmpeg silence trim (local whisper uses VAD); failure = raw upload. |
| `stt.cloud_trim_threshold_db` | int | `-40` | quieter than this counts as silence |
| `stt.deepinfra` | section | `{}` | deepinfra: empty model = first stt-tagged model from the live catalog; optional "base_url" overrides it for STT |
| `stt.deepinfra.model` | str | ```` | deepinfra: empty model = first stt-tagged model from the live catalog; optional "base_url" overrides it for STT |
| `stt.echo_transcripts` | bool | `true` | Echo the raw transcript of gateway voice messages back as a 🎙️ message. |
| `stt.elevenlabs` | section | `{}` | — |
| `stt.elevenlabs.diarize` | bool | `false` | — |
| `stt.elevenlabs.language_code` | str | ```` | scribe_v2, scribe_v1 blank = inherit stt.language; set "eng", "spa", ... to force |
| `stt.elevenlabs.model_id` | str | ``scribe_v2`` | scribe_v2, scribe_v1 |
| `stt.elevenlabs.tag_audio_events` | bool | `false` | scribe_v2, scribe_v1 blank = inherit stt.language; set "eng", "spa", ... to force |
| `stt.enabled` | bool | `true` | — |
| `stt.gemini` | section | `{}` | gemini mode: verbatim \| smart (drops fillers, applies spoken self-corrections); blank language = stt.language |
| `stt.gemini.language` | str | ```` | gemini mode: verbatim \| smart (drops fillers, applies spoken self-corrections); blank language = stt.language |
| `stt.gemini.mode` | str | ``verbatim`` | gemini mode: verbatim \| smart (drops fillers, applies spoken self-corrections); blank language = stt.language |
| `stt.gemini.model` | str | ``gemini-transcribe-1`` | gemini mode: verbatim \| smart (drops fillers, applies spoken self-corrections); blank language = stt.language |
| `stt.groq` | section | `{}` | — |
| `stt.groq.language` | str | ```` | whisper-large-v3-turbo, whisper-large-v3 blank = inherit stt.language; set "en", "es", ... to force |
| `stt.groq.model` | str | ``whisper-large-v3-turbo`` | whisper-large-v3-turbo, whisper-large-v3 |
| `stt.language` | str | ``en`` | No seeded "provider" (stored = explicit pick; unset = Nous if signed in, else local): local \| groq \| openai \| mistral \| elevenlabs \| deepinfra \| xai \| gemini. Global language hint unless a per-provider one overrides it; "en" because Whisper auto-detect misreads short clips; "" = auto; "es", ... |
| `stt.local` | section | `{}` | quieter than this counts as silence how much of each pause survives (natural pacing) |
| `stt.local.initial_prompt` | str | ```` | tiny, base, small, medium, large-v3, turbo blank = inherit stt.language; set "en", "es", ... to force |
| `stt.local.language` | str | ```` | tiny, base, small, medium, large-v3, turbo blank = inherit stt.language; set "en", "es", ... to force |
| `stt.local.logprob_threshold` | float | `-1.0` | — |
| `stt.local.model` | str | ``base`` | tiny, base, small, medium, large-v3, turbo |
| `stt.local.no_speech_prob_threshold` | float | `0.6` | min silence (ms) that splits speech chunks |
| `stt.local.unload_after_idle_seconds` | int | `0` | 0 = never; e.g. 300 frees the model after 5min |
| `stt.local.vad` | bool | `true` | Anti-hallucination (faster-whisper decodes junk from silence). vad: Silero filter (false = raw audio, for music/ambient). A segment is dropped only if no_speech_prob ABOVE no_speech_prob_threshold AND avg_logprob BELOW logprob_threshold. |
| `stt.local.vad_min_silence_ms` | int | `500` | min silence (ms) that splits speech chunks |
| `stt.mistral` | section | `{}` | — |
| `stt.mistral.language` | str | ```` | voxtral-mini-latest, voxtral-mini-2602 blank = inherit stt.language; set "en", "es", ... to force |
| `stt.mistral.model` | str | ``voxtral-mini-latest`` | voxtral-mini-latest, voxtral-mini-2602 |
| `stt.openai` | section | `{}` | — |
| `stt.openai.language` | str | ```` | stt.streaming; the one model with mid-utterance deltas blank = inherit stt.language; set "en", "es", ... to force |
| `stt.openai.max_retries` | int | `1` | stt.streaming; the one model with mid-utterance deltas blank = inherit stt.language; set "en", "es", ... to force seconds; allow self-hosted backends time to cold-start OpenAI SDK transport retries |
| `stt.openai.model` | str | ``whisper-1`` | whisper-1, gpt-4o-mini-transcribe, gpt-4o-transcribe, gpt-transcribe |
| `stt.openai.streaming_model` | str | ``gpt-live-transcribe`` | stt.streaming; the one model with mid-utterance deltas |
| `stt.openai.timeout` | int | `60` | stt.streaming; the one model with mid-utterance deltas blank = inherit stt.language; set "en", "es", ... to force seconds; allow self-hosted backends time to cold-start |
| `stt.streaming` | bool | `false` | live partial text while speaking (openai/xai/elevenlabs); failure = file path |
| `stt.xai` | section | `{}` | — |
| `stt.xai.language` | str | ```` | "" = STT_XAI_MODEL or grok-voice-transcribe-2.0; or grok-voice-transcribe-1.0 blank = inherit stt.language; set "en", "es", ... to force |
| `stt.xai.model` | str | ```` | "" = STT_XAI_MODEL or grok-voice-transcribe-2.0; or grok-voice-transcribe-1.0 |

### `telegram`

| Path | Type | Default | Notes |
|---|---|---|---|
| `telegram` | section | `{}` | — |
| `telegram.allowed_chats` | str | ```` | if set, ONLY respond in these group/supergroup chat IDs |
| `telegram.channel_prompts` | dict | `{}` | add 👀/✅/❌ reactions to messages during processing per-chat/topic ephemeral system prompts (topics inherit from parent group) |
| `telegram.extra` | section | `{}` | if set, ONLY respond in these group/supergroup chat IDs |
| `telegram.extra.allow_cjk_rich_messages` | bool | `false` | rich_drafts (experimental): rich DM previews; off: Desktop/macOS overlays draft frames. plain: raw previews that only grow CJK stays on legacy MarkdownV2 (Telegram Desktop/macOS garbles rich CJK, #47653); set True on an unaffected client to get native rich tables for CJK. |
| `telegram.extra.dm_topic_auto_transfer` | bool | `false` | /topic mode: root-DM message opens a fresh topic |
| `telegram.extra.plain_drafts` | bool | `false` | rich_drafts (experimental): rich DM previews; off: Desktop/macOS overlays draft frames. plain: raw previews that only grow |
| `telegram.extra.rich_drafts` | bool | `false` | rich_drafts (experimental): rich DM previews; off: Desktop/macOS overlays draft frames. plain: raw previews that only grow |
| `telegram.extra.rich_messages` | bool | `false` | Bot API 10.1 native rich messages (tables/task lists/math). Off = legacy MarkdownV2, since rich messages are hard to copy as plain text. |
| `telegram.reactions` | bool | `false` | add 👀/✅/❌ reactions to messages during processing |

### `telemetry`

| Path | Type | Default | Notes |
|---|---|---|---|
| `telemetry` | section | `{}` | Privacy-safe aggregate metrics in this profile's local telemetry dir. Collection (`enabled`) and upload to Nous (`send`) are separate keys that every consent surface sets together; see apps/docs/content/en/developer-guide/relay-shared-metrics.md Appendix A for consent/retention. |
| `telemetry.shared_metrics` | section | `{}` | — |
| `telemetry.shared_metrics.enabled` | bool | `false` | — |
| `telemetry.shared_metrics.endpoint` | str | ``https://telemetry.nousresearch.com/v1/telemetry`` | Ingest endpoint (override for staging/local). Deliberately NOT env- overridable. Non-HTTPS refused unless the host is localhost. |
| `telemetry.shared_metrics.send` | bool | `false` | Requires `enabled` (`send` alone logs an error). A package is sent only if its whole period is inside a recorded consent window. |

### `terminal`

| Path | Type | Default | Notes |
|---|---|---|---|
| `terminal` | section | `{}` | — |
| `terminal.auto_source_bashrc` | bool | `true` | Source ~/.profile, ~/.bash_profile, ~/.bashrc in the snapshot login shell to capture PATH additions, functions, and aliases that `bash -l -c` misses (bash skips bashrc when non-interactive; Debian/Ubuntu ~/.bashrc short-circuits). ~/.profile and ~/.bash_profile go first because n/nvm/asdf write PATH exports there without an interactivity guard. Turn off if an rc file misbehaves when sourced non-interactively (exits on TTY check). |
| `terminal.backend` | str | ``local`` | — |
| `terminal.client_env_passthrough` | list | `[]` | Extra non-secret toolchain names a CLI/TUI client sends for its tools |
| `terminal.container_cpu` | int | `1` | vercel_sandbox backend only: a Vercel-managed or VCR image deprecated by Vercel; a legacy runtime pin (node24 \| node22 \| python3.13) overrides vercel_image Container limits (docker, modal, daytona, vercel_sandbox, container plugin backends; not local/ssh). |
| `terminal.container_disk` | int | `51200` | MB (default 5GB) MB (default 50GB) |
| `terminal.container_memory` | int | `5120` | MB (default 5GB) |
| `terminal.container_persistent` | bool | `true` | MB (default 5GB) MB (default 50GB) Persist filesystem across sessions |
| `terminal.cwd` | str | ``.`` | Use current directory |
| `terminal.daemon_term_grace_seconds` | float | `2.0` | Seconds between SIGTERM and escalated SIGKILL for host process trees (browser daemons). 0 = SIGTERM only. |
| `terminal.daytona_image` | str | ``nousresearch/hermes-sandbox:desktop`` | — |
| `terminal.degraded_mode` | str | ``warn`` | Remote-backend connection-class failures (SSH host unreachable, Docker daemon down): "warn" = structured degraded tool result with reason + retry hint; "fail" = raise error + traceback. |
| `terminal.docker_env` | dict | `{}` | Exact key-value env pairs set inside Docker containers (unlike docker_forward_env, which reads host values) — useful under systemd without the user's shell env. Example: {"SSH_AUTH_SOCK": "/run/user/1000/ssh-agent.sock"} |
| `terminal.docker_extra_args` | list | `[]` | mount host cwd at /workspace (weakens isolation) false = --network=none, no network access from commands Extra flags passed verbatim to docker run |
| `terminal.docker_forward_env` | list | `[]` | — |
| `terminal.docker_image` | str | ``nousresearch/hermes-sandbox:desktop`` | The default sandbox for every container backend: the nikolaik/python-nodejs base (Python 3.13 / Node 26) plus a display stack, so Bot Screen, computer_use and the bot's browser run INSIDE the sandbox and the pane can watch them (see bot_desktop). |
| `terminal.docker_mount_cwd_to_workspace` | bool | `false` | mount host cwd at /workspace (weakens isolation) |
| `terminal.docker_network` | bool | `true` | mount host cwd at /workspace (weakens isolation) false = --network=none, no network access from commands |
| `terminal.docker_run_as_host_user` | bool | `false` | Run the container as the host uid:gid (`--user`) so files written to bind mounts (docker_volumes, persistent workspace, mounted cwd) are owned by you, not root. Off by default for images whose entrypoints must start as root (e.g. the bundled Hermes image, which drops to `hermes` via s6-setuidgid). When on, SETUID/SETGID caps are omitted. |
| `terminal.docker_shared_container_key` | str | ```` | Trusted profiles sharing one Docker container identity; empty = per-profile boundary. |
| `terminal.docker_shm_size` | str | ``1g`` | mount host cwd at /workspace (weakens isolation) false = --network=none, no network access from commands Extra flags passed verbatim to docker run /dev/shm size for the Docker sandbox. Docker's 64 MB default silently breaks Chromium/Playwright and PyTorch DataLoader workers; tmpfs is lazily allocated so the higher ceiling is free until used. "" or "0" = omit the flag (Docker default). |
| `terminal.docker_snap_compat` | bool | `false` | Snap-packaged Docker under AppArmor (Ubuntu cloud images; LP#1908448) refuses to exec anything under `--init` or `--security-opt no-new-privileges` ("operation not permitted"). True drops those two flags; every other hardening stays. See #9730. |
| `terminal.docker_volumes` | list | `[]` | MB (default 5GB) MB (default 50GB) Persist filesystem across sessions Docker volume mounts, "host_path:container_path" (docker -v syntax), e.g. ["/home/user/.hermes/cache/documents:/output"]. For gateway MEDIA delivery, write to /output/... inside Docker and emit the host-visible path in MEDIA:, not the container one. |
| `terminal.env_passthrough` | list | `[]` | 2 unchanged wait/poll -> notify_on_complete + stop; False = old polling Env vars passed into sandboxed terminal/execute_code (plus skill-declared required_environment_variables). |
| `terminal.font_family` | str | ```` | CSS font-family for the desktop app's xterm.js terminal (e.g. "'CaskaydiaCoveNerdFont', monospace"). Empty = built-in default ("'JetBrains Mono', 'Cascadia Code', 'SF Mono', Menlo, Consolas, monospace"). Lets users use a Nerd Font without patching the app. |
| `terminal.home_mode` | str | ``auto`` | HOME for host tool subprocesses: "auto" = host keeps the real OS-user HOME, containers use HERMES_HOME/home; "real" = force real HOME; "profile" = force HERMES_HOME/home when it exists (strict per-profile isolation). |
| `terminal.modal_image` | str | ``nousresearch/hermes-sandbox:desktop`` | — |
| `terminal.modal_mode` | str | ``auto`` | — |
| `terminal.oneshot_completion_wait_seconds` | float | `600.0` | Max seconds a one-shot CLI run (-q/-Q/-z) lingers for tracked notify_on_complete background processes to finish. The dying parent owns their stdout pipes, so exiting immediately kills the delivery (e.g. Bot Mode handoff replies via message_agent / bot_relay). Plain background processes without notify_on_complete are never waited on. 0 disables. |
| `terminal.persistent_shell` | bool | `true` | SSH: carry exported env vars between commands (cwd always carries). false = every command starts from the login env, profile functions included. Local: TERMINAL_LOCAL_PERSISTENT. |
| `terminal.process_wait_auto_notify` | bool | `true` | 2 unchanged wait/poll -> notify_on_complete + stop; False = old polling |
| `terminal.shell_init_files` | list | `[]` | Extra files sourced in the login shell when building the per-session env snapshot — for nvm/pyenv/asdf/PATH entries registered by files a bash login shell skips (~/.bashrc, ~/.zshrc, ~/.zprofile). Supports ~ and ${VAR}; missing files skipped. When empty and the shell is bash, ~/.profile, ~/.bash_profile, ~/.bashrc are auto-sourced in that order (see auto_source_bashrc). |
| `terminal.ssh_passthrough_env` | bool | `true` | — |
| `terminal.ssh_sync_files` | bool | `true` | — |
| `terminal.sync_back_max_bytes` | int | `2147483648` | Extra non-secret toolchain names a CLI/TUI client sends for its tools Remote-backend sync-back refuses to extract a downloaded state archive larger than this (bytes); raise it for a ~/.hermes tree that legitimately exceeds 2 GiB. |
| `terminal.temp_dir` | str | ```` | Use current directory Root for terminal session temp files (background logs/pid/exit files, code-exec sandboxes). Empty = TMPDIR/TMP/TEMP if set, else HERMES_HOME/cache/terminal (auto-pruned after 72h) — NOT tmpfs /tmp, which is RAM-capped and fills under load. Must be an existing absolute POSIX path; user-set paths are never auto-pruned. |
| `terminal.timeout` | int | `180` | — |
| `terminal.vercel_image` | str | ``vercel/sandbox/universal:latest`` | vercel_sandbox backend only: a Vercel-managed or VCR image |
| `terminal.vercel_runtime` | str | ```` | vercel_sandbox backend only: a Vercel-managed or VCR image deprecated by Vercel; a legacy runtime pin (node24 \| node22 \| python3.13) overrides vercel_image |

### `timezone`

| Path | Type | Default | Notes |
|---|---|---|---|
| `timezone` | str | ```` | IANA timezone (e.g. "Asia/Kolkata", "America/New_York"). Empty = server-local time. |

### `tool_loop_guardrails`

| Path | Type | Default | Notes |
|---|---|---|---|
| `tool_loop_guardrails` | section | `{}` | Tool loop guardrails: warnings and the identical-call steer (not run again, turn continues) are on everywhere; hard_stop_enabled only governs the same_tool_failure turn halt. |
| `tool_loop_guardrails.hard_stop_after` | section | `{}` | — |
| `tool_loop_guardrails.hard_stop_after.exact_failure` | int | `5` | — |
| `tool_loop_guardrails.hard_stop_after.idempotent_no_progress` | int | `5` | — |
| `tool_loop_guardrails.hard_stop_after.same_tool_failure` | int | `8` | — |
| `tool_loop_guardrails.hard_stop_enabled` | bool | `false` | — |
| `tool_loop_guardrails.loop_caps` | section | `{}` | Per-turn hard ceilings for runaway-prone tools; counters reset every turn, always on regardless of the thresholds above. Dozens of searches/subagents in ONE turn is already pathological, hence low defaults. 0 = unlimited. |
| `tool_loop_guardrails.loop_caps.max_subagents` | int | `50` | web_search calls per turn subagents spawned per turn |
| `tool_loop_guardrails.loop_caps.max_web_searches` | int | `50` | web_search calls per turn |
| `tool_loop_guardrails.non_interactive_hard_stop_enabled` | bool | `true` | Unattended gateway/cron platforms halt on same_tool_failure by default (nobody can /stop a model that ignores warnings); interactive cli/tui/desktop/acp stay warning-only there. |
| `tool_loop_guardrails.warn_after` | section | `{}` | — |
| `tool_loop_guardrails.warn_after.exact_failure` | int | `2` | — |
| `tool_loop_guardrails.warn_after.idempotent_no_progress` | int | `2` | — |
| `tool_loop_guardrails.warn_after.same_tool_failure` | int | `3` | — |
| `tool_loop_guardrails.warnings_enabled` | bool | `true` | — |

### `tool_output`

| Path | Type | Default | Notes |
|---|---|---|---|
| `tool_output` | section | `{}` | Tool-output truncation. max_bytes: terminal_tool output cap in chars (head+tail kept; 50_000 ≈ 12-15K tokens). max_lines: max `limit` one read_file call may request before clamping. max_line_length: per-line cap in read_file's line-numbered view (chars). |
| `tool_output.max_bytes` | int | `50000` | Tool-output truncation. max_bytes: terminal_tool output cap in chars (head+tail kept; 50_000 ≈ 12-15K tokens). max_lines: max `limit` one read_file call may request before clamping. max_line_length: per-line cap in read_file's line-numbered view (chars). |
| `tool_output.max_line_length` | int | `2000` | Tool-output truncation. max_bytes: terminal_tool output cap in chars (head+tail kept; 50_000 ≈ 12-15K tokens). max_lines: max `limit` one read_file call may request before clamping. max_line_length: per-line cap in read_file's line-numbered view (chars). |
| `tool_output.max_lines` | int | `2000` | Tool-output truncation. max_bytes: terminal_tool output cap in chars (head+tail kept; 50_000 ≈ 12-15K tokens). max_lines: max `limit` one read_file call may request before clamping. max_line_length: per-line cap in read_file's line-numbered view (chars). |

### `tools`

| Path | Type | Default | Notes |
|---|---|---|---|
| `tools` | section | `{}` | Tool Search replaces deferred tools in the model-facing array with the tool_search / tool_describe / tool_call bridges and surfaces them on demand. Working-set core tools stay eager, while the explicit ``defer`` list below may include cold, event-triggered built-ins as well as plugin/MCP tools. |
| `tools.connectors` | section | `{}` | Remote connector discovery/lifecycle through the Nous tool gateway. The flag is the user's off switch; availability additionally requires the portal sign-in every managed tool gates on. |
| `tools.connectors.enabled` | bool | `true` | Remote connector discovery/lifecycle through the Nous tool gateway. The flag is the user's off switch; availability additionally requires the portal sign-in every managed tool gates on. |
| `tools.tool_search` | section | `{}` | — |
| `tools.tool_search.defer` | list | `[`computer_use`, `session_search`, `image_generate`, `todo_list`, `process_manage`, `cr...` | Tools replaced by the bridge by default. This list intentionally includes cold, event-triggered built-ins; an explicit list replaces it wholesale and [] keeps every tool eager. The runtime fallback in tools/deferral.py derives from this value. |
| `tools.tool_search.enabled` | str | ``auto`` | Tiered: tier 0 (no deferred tools) = everything eager; tier 1 = bridge + a name+description manifest when it fits the budget (degrades to names-only); tier 2 (over budget even names-only, e.g. ~3,300-tool APIs) = bare bridge + a one-line-per-server summary (name + tool count). "auto"\|"on" = activate when at least one deferred tool exists ("auto" is an alias of "on" today, reserved for a future budget-gated mode; keep it the default so explicit "on"/"off" pins are unaffected). "off" = pass-through, no bridge. |
| `tools.tool_search.listing` | str | ``auto`` | Catalog listing embedded in the bridge description (name + first sentence ≤60 chars, grouped by server/toolset). "auto" = include when it fits (falls back to names-only, then bare tier-2 bridge); "on" = same rendering, explicit intent; "off" = always the bare bridge. |
| `tools.tool_search.listing_max_tokens` | int | `4000` | Absolute cap on the embedded listing in tokens (chars/4), regardless of context size. Range 200..60000. |
| `tools.tool_search.max_search_limit` | int | `25` | Hard upper bound the model may request via `limit` (per query). Range 1..50. |
| `tools.tool_search.search_default_limit` | int | `5` | Hits per query when the model omits `limit`. Range 1..max_search_limit. |
| `tools.tool_search.threshold_pct` | int | `5` | Listing budget as % of the model's context length; effective budget = min(this % of context, listing_max_tokens). Range 0..100. |

### `toolsets`

| Path | Type | Default | Notes |
|---|---|---|---|
| `toolsets` | list | `[`hermes-cli`]` | — |

### `tts`

| Path | Type | Default | Notes |
|---|---|---|---|
| `tts` | section | `{}` | Text-to-speech. Each provider accepts an optional `max_text_length:` override for the per-request input-character cap; omit to use the provider's documented limit (OpenAI 4096, xAI 15000, MiniMax 10000, ElevenLabs 5k-40k model-aware, Gemini 32000, Edge 5000, Mistral 4000, NeuTTS/KittenTTS 2000). |
| `tts.deepinfra` | section | `{}` | — |
| `tts.deepinfra.model` | str | ```` | empty = first tts-tagged model from the live catalog |
| `tts.deepinfra.voice` | str | ``default`` | empty = first tts-tagged model from the live catalog |
| `tts.edge` | section | `{}` | — |
| `tts.edge.voice` | str | ``en-US-AriaNeural`` | Popular: AriaNeural, JennyNeural, AndrewNeural, BrianNeural, SoniaNeural |
| `tts.elevenlabs` | section | `{}` | — |
| `tts.elevenlabs.model_id` | str | ``eleven_multilingual_v2`` | Adam |
| `tts.elevenlabs.voice_id` | str | ``pNInz6obpgDQGcFmaJgB`` | Adam |
| `tts.gemini` | section | `{}` | — |
| `tts.gemini.audio_tags` | bool | `false` | Gemini 3.1: aux-model rewrite inserts [audio tags] into the TTS script only. |
| `tts.gemini.model` | str | ``gemini-2.5-flash-preview-tts`` | — |
| `tts.gemini.persona_prompt_file` | str | ```` | Optional local text file with performance direction; may include a `{transcript}` placeholder, else the live transcript is appended. |
| `tts.gemini.voice` | str | ``Kore`` | — |
| `tts.keep_warm_seconds` | int | `60` | Seconds a local engine (Piper, KittenTTS) stays loaded after the last speech toggle turns off, so a quick re-activation (wake word, voice-chat restart) skips the reload. 0 unloads immediately. |
| `tts.kittentts` | section | `{}` | — |
| `tts.kittentts.model` | str | ``KittenML/kitten-tts-nano-0.8-int8`` | nano 25MB; micro 41MB; mini 80MB |
| `tts.kittentts.voice` | str | ``Jasper`` | nano 25MB; micro 41MB; mini 80MB |
| `tts.minimax` | section | `{}` | — |
| `tts.minimax.model` | str | ``speech-02-hd`` | — |
| `tts.minimax.voice_id` | str | ``English_expressive_narrator`` | — |
| `tts.mistral` | section | `{}` | — |
| `tts.mistral.model` | str | ``voxtral-mini-tts-2603`` | — |
| `tts.mistral.voice_id` | str | ``c69964a6-ab8b-4f8a-9465-ec0925096ec8`` | Paul - Neutral |
| `tts.neutts` | section | `{}` | — |
| `tts.neutts.device` | str | ``cpu`` | path to reference voice audio (empty = bundled default) path to reference voice transcript (empty = bundled default) HuggingFace model repo cpu, cuda, or mps |
| `tts.neutts.model` | str | ``neuphonic/neutts-air-q4-gguf`` | path to reference voice audio (empty = bundled default) path to reference voice transcript (empty = bundled default) HuggingFace model repo |
| `tts.neutts.ref_audio` | str | ```` | path to reference voice audio (empty = bundled default) |
| `tts.neutts.ref_text` | str | ```` | path to reference voice audio (empty = bundled default) path to reference voice transcript (empty = bundled default) |
| `tts.openai` | section | `{}` | — |
| `tts.openai.consent_attestation` | str | ```` | Body field for compatible servers whose cloned voices demand it (400 consent_required). |
| `tts.openai.instructions` | str | ``Speak warmly and conversationally, at a natural, relaxed pace.`` | — |
| `tts.openai.model` | str | ``gpt-4o-mini-tts`` | — |
| `tts.openai.pcm_sample_rate` | int | `24000` | Raw PCM rate for streaming playback. OpenAI emits 24 kHz; a compatible endpoint that reports its rate (X-Audio-Sample-Rate header) overrides this automatically. |
| `tts.openai.voice` | str | ```` | gpt-4o-mini-tts: alloy ash ballad cedar coral echo fable marin nova onyx sage shimmer verse. Empty: marin for gpt-*-tts on OpenAI/Nous, alloy for tts-1(-hd) and a custom base_url. |
| `tts.piper` | section | `{}` | — |
| `tts.piper.voice` | str | ``en_US-lessac-medium`` | Voice name (downloaded on first use) or absolute path to a .onnx file; list: github.com/OHF-Voice/piper1-gpl/blob/main/docs/VOICES.md. Optional keys: voices_dir (~/.hermes/cache/piper-voices/), use_cuda, length_scale (2.0 = twice as slow), noise_scale, noise_w_scale, volume, normalize_audio. |
| `tts.provider` | str | ``edge`` | "edge" (free) \| "elevenlabs" (premium) \| "openai" \| "xai" \| "minimax" \| "mistral" \| "gemini" \| "deepinfra" \| "neutts" (local) \| "kittentts" (local) \| "piper" (local) |
| `tts.streaming` | section | `{}` | — |
| `tts.streaming.min_len` | int | `20` | Shortest first sentence (chars) spoken on its own by streaming TTS; shorter openers ride with the next sentence. 20 suits English; CJK voice setups use ~6. |
| `tts.xai` | section | `{}` | — |
| `tts.xai.auto_speech_tags` | bool | `false` | or a custom voice ID (docs.x.ai custom voices) BCP-47 code ("en", "pt-BR") or "auto" 0.7–1.5 insert expressive audio tags via LLM rewrite |
| `tts.xai.bit_rate` | int | `128000` | or a custom voice ID (docs.x.ai custom voices) BCP-47 code ("en", "pt-BR") or "auto" 0.7–1.5 insert expressive audio tags via LLM rewrite 0–2, trades quality for lower latency 22050 / 24000 / 44100 / 48000 MP3 bitrate; only applies when codec=mp3 |
| `tts.xai.language` | str | ``en`` | or a custom voice ID (docs.x.ai custom voices) BCP-47 code ("en", "pt-BR") or "auto" |
| `tts.xai.optimize_streaming_latency` | int | `0` | or a custom voice ID (docs.x.ai custom voices) BCP-47 code ("en", "pt-BR") or "auto" 0.7–1.5 insert expressive audio tags via LLM rewrite 0–2, trades quality for lower latency |
| `tts.xai.sample_rate` | int | `24000` | or a custom voice ID (docs.x.ai custom voices) BCP-47 code ("en", "pt-BR") or "auto" 0.7–1.5 insert expressive audio tags via LLM rewrite 0–2, trades quality for lower latency 22050 / 24000 / 44100 / 48000 |
| `tts.xai.speed` | float | `1.0` | or a custom voice ID (docs.x.ai custom voices) BCP-47 code ("en", "pt-BR") or "auto" 0.7–1.5 |
| `tts.xai.voice_id` | str | ``eve`` | or a custom voice ID (docs.x.ai custom voices) |

### `updates`

| Path | Type | Default | Notes |
|---|---|---|---|
| `updates` | section | `{}` | — |
| `updates.auto_switch_parked_branch` | bool | `true` | If the checkout is parked on a feature branch and the tree is clean, switch to the update target (commits stay on the branch; a loud notice names it) so non-interactive updates keep working. A DIRTY tree blocks the switch and the code update is SKIPPED with a loud warning. False = never auto-switch. |
| `updates.backup_keep` | int | `5` | Full backup zips to retain (older pruned after each success; floored to 1 so the newest is always kept). The quick snapshot always keeps exactly 1. |
| `updates.check` | bool | `true` | Passive version/banner checks only; explicit `hermes update --check` remains enabled. |
| `updates.non_interactive_local_changes` | str | ``stash`` | Uncommitted source-tree changes during NON-interactive updates (desktop, gateway — no TTY; interactive updates always stash and ask). stash = stash, pull, restore on top (conflicts stay in a git stash). discard = stash and drop after the pull (stash-and-drop, not reset --hard + clean -fd, so ignored paths like node_modules/venv are never touched). |
| `updates.parked_branch_strategy` | str | ``switch`` | Clean parked branch with unmerged commits: switch = move to the update target, commits stay on the branch (never conflicts). update_in_place = for a maintained custom branch: merge origin/<target> INTO it after leaving a pre-update-<stamp> tag; a conflict stops the update cleanly. `hermes update --switch-branch` overrides to switch for one run. |
| `updates.pre_update_backup` | str | ``quick`` | Pre-update backup. quick = snapshot small critical state (pairing JSONs, cron jobs, config.yaml, .env, auth.json, profile DBs) into <HERMES_HOME>/state-snapshots/, skipping files >1 GiB; restore via ``/snapshot``. full = quick PLUS a ``hermes backup`` zip in <HERMES_HOME>/backups/ (``hermes import`` restores; slow on large homes; ``--backup`` forces once). off = none (``--no-backup`` forces once). Legacy booleans: true -> full, false -> off. Pre-update safety backup — ONE consolidated mechanism, three modes: Files over 1 GiB (e.g. a bloated state.db) are skipped with a warning so the snapshot stays fast. This is the #48200 (wrong-path wipe) safety net. |
| `updates.refresh_cua_driver` | bool | `true` | Refresh an installed cua-driver during `hermes update` (best-effort, macOS only). Turn off e.g. on non-admin accounts where /Applications isn't writable. |

### `vault`

| Path | Type | Default | Notes |
|---|---|---|---|
| `vault` | section | `{}` | External secret sources — pull credentials from secret managers at startup instead of storing them in ~/.hermes/.env. Browser credential vault: which login sources browser_vault may draw from. The local encrypted vault (`hermes vault add`, Desktop → Settings → Credential Vault) is always on. External password managers are unlocked per session with a masked master-password prompt; headless sessions (cron, webhook, API) never prompt and see them as locked. |
| `vault.bitwarden` | section | `{}` | — |
| `vault.bitwarden.binary_path` | str | ```` | `bw` CLI (Password Manager, not Secrets Manager); run `bw login` once first. absolute path to bw; empty = PATH. |
| `vault.bitwarden.enabled` | bool | `true` | `bw` CLI (Password Manager, not Secrets Manager); run `bw login` once first. |
| `vault.key_storage` | str | ``file`` | NEW vault's key: file (0600 vault.key) \| keychain (OS; file if none). See `hermes vault key`. |
| `vault.onepassword` | section | `{}` | NEW vault's key: file (0600 vault.key) \| keychain (OS; file if none). See `hermes vault key`. detected managers are login sources unless the user opts out (enabled: false) |
| `vault.onepassword.account` | str | ```` | NEW vault's key: file (0600 vault.key) \| keychain (OS; file if none). See `hermes vault key`. detected managers are login sources unless the user opts out (enabled: false) `op` CLI: Login items with a website URL become fillable handles. account shorthand for `op --account`; empty = default account. |
| `vault.onepassword.binary_path` | str | ```` | NEW vault's key: file (0600 vault.key) \| keychain (OS; file if none). See `hermes vault key`. detected managers are login sources unless the user opts out (enabled: false) `op` CLI: Login items with a website URL become fillable handles. account shorthand for `op --account`; empty = default account. absolute path to op; empty = PATH. |
| `vault.onepassword.enabled` | bool | `true` | NEW vault's key: file (0600 vault.key) \| keychain (OS; file if none). See `hermes vault key`. detected managers are login sources unless the user opts out (enabled: false) `op` CLI: Login items with a website URL become fillable handles. |
| `vault.onepassword.service_account_token_env` | str | ``OP_SERVICE_ACCOUNT_TOKEN`` | NEW vault's key: file (0600 vault.key) \| keychain (OS; file if none). See `hermes vault key`. detected managers are login sources unless the user opts out (enabled: false) `op` CLI: Login items with a website URL become fillable handles. account shorthand for `op --account`; empty = default account. absolute path to op; empty = PATH. Env var holding a service-account token (headless auth, no unlock prompt). Unset = prompt. |

### `vertex`

| Path | Type | Default | Notes |
|---|---|---|---|
| `vertex` | section | `{}` | Google Vertex AI (Gemini). Auth is OAuth2 from a service-account JSON or ADC, NOT an API key; the credential path lives in .env (VERTEX_CREDENTIALS_PATH / GOOGLE_APPLICATION_CREDENTIALS). Bridged to VERTEX_PROJECT_ID / VERTEX_REGION. |
| `vertex.project_id` | str | ```` | GCP project ID. Empty → project_id from the service-account JSON (or ADC). |
| `vertex.region` | str | ``global`` | "global" is required for Gemini 3.x preview models (regional endpoints silently 404); use e.g. "us-central1" only if your models are region-pinned. |

### `vision`

| Path | Type | Default | Notes |
|---|---|---|---|
| `vision` | section | `{}` | Native images (vision_analyze, browser screenshots, replayed user images) are re-sent on every later call. |
| `vision.embed_target_bytes` | int | `262144` | Byte budget for one embedded image (clamped 64 KiB..4 MiB). Raise it for dense phone screenshots of tables the model calls "unreadable" at 256 KB. |
| `vision.max_calls_per_image` | null | `null` | How often vision_analyze may embed the SAME image (region crops included) per session. null = 3 inside delegated subagents (they run unattended), unlimited for the main agent; an explicit number applies everywhere; 0 = unlimited. |
| `vision.replay_recent_images` | int | `3` | newest user images re-sent on turns rebuilt from state.db; 0 = off |

### `voice`

| Path | Type | Default | Notes |
|---|---|---|---|
| `voice` | section | `{}` | — |
| `voice.auto_tts` | bool | `false` | — |
| `voice.auto_tts_mode` | str | ``all`` | — |
| `voice.barge_in` | bool | `true` | — |
| `voice.barge_in_grace_seconds` | float | `0.5` | — |
| `voice.barge_in_threshold_multiplier` | float | `3.0` | — |
| `voice.beep_enabled` | bool | `true` | — |
| `voice.beep_volume` | float | `0.3` | — |
| `voice.client_direct` | bool | `true` | — |
| `voice.concise_responses` | bool | `true` | — |
| `voice.elevenlabs_live` | section | `{}` | — |
| `voice.elevenlabs_live.instructions` | str | ```` | — |
| `voice.elevenlabs_live.model` | str | ``eleven_realtime_v1_mini`` | — |
| `voice.elevenlabs_live.voice` | str | ``brian`` | — |
| `voice.endpoint_max_ms` | int | `1400` | — |
| `voice.endpoint_ms` | int | `600` | — |
| `voice.gemini_live` | section | `{}` | — |
| `voice.gemini_live.google_search` | bool | `false` | — |
| `voice.gemini_live.instructions` | str | ```` | — |
| `voice.gemini_live.model` | str | ``gemini-3.8-live`` | — |
| `voice.gemini_live.turn_detection` | str | ``balanced`` | — |
| `voice.gemini_live.voice` | str | ``Kore`` | — |
| `voice.gpt_live` | section | `{}` | — |
| `voice.gpt_live.auth` | str | ``auto`` | — |
| `voice.gpt_live.instructions` | str | ```` | — |
| `voice.gpt_live.model` | str | ``gpt-live-1.1`` | — |
| `voice.gpt_live.voice` | str | ``cedar`` | — |
| `voice.greeting` | bool | `true` | — |
| `voice.grok_live` | section | `{}` | — |
| `voice.grok_live.auth` | str | ``auto`` | — |
| `voice.grok_live.discord` | bool | `false` | — |
| `voice.grok_live.discord_text_mirror` | bool | `false` | — |
| `voice.grok_live.full_duplex` | bool | `false` | — |
| `voice.grok_live.idle_pause_seconds` | int | `120` | — |
| `voice.grok_live.instructions` | str | ```` | — |
| `voice.grok_live.model` | str | ``grok-voice-latest`` | — |
| `voice.grok_live.require_wake_name` | str | ``auto`` | — |
| `voice.grok_live.voice` | str | ``ara`` | — |
| `voice.grok_live.wake_names` | list | `[]` | — |
| `voice.input_device` | null | `null` | — |
| `voice.instructions` | str | ```` | — |
| `voice.max_recording_seconds` | int | `120` | — |
| `voice.output_device` | null | `null` | — |
| `voice.record_key` | str | ``ctrl+b`` | — |
| `voice.silence_duration` | float | `3.0` | — |
| `voice.silence_threshold` | int | `200` | — |
| `voice.stop_phrases` | list | `[`stop`]` | — |
| `voice.streaming_stt` | str | ``auto`` | — |
| `voice.submit_mode` | str | ``direct`` | — |
| `voice.thinking_sound` | bool | `true` | — |
| `voice.voice_chat_mode` | str | ``auto`` | — |

### `wake_word`

| Path | Type | Default | Notes |
|---|---|---|---|
| `wake_word` | section | `{}` | "Hey Hermes" hands-free wake word: always-on, on-device hotword detection that starts a fresh voice session. Off by default; toggle with /wake. |
| `wake_word.capture` | str | ``auto`` | eligible surface: "auto" (first claimant) \| "cli" \| "tui" \| "gui" PortAudio input device index/name; null = process default auto \| local \| client (desktop streams mic via wake.feed) |
| `wake_word.confirmation_frames` | int | `3` | 0.0-1.0 threshold, consistent across engines (higher = stricter) openWakeWord/pyopen-wakeword only: consecutive over-threshold frames to fire (higher = fewer false triggers, more latency; 1 = single-frame) |
| `wake_word.enabled` | bool | `false` | — |
| `wake_word.input_device` | null | `null` | eligible surface: "auto" (first claimant) \| "cli" \| "tui" \| "gui" PortAudio input device index/name; null = process default |
| `wake_word.openwakeword` | section | `{}` | — |
| `wake_word.openwakeword.model` | str | ``hey_hermes`` | "hey_hermes" \| built-in openWakeWord name ("hey_jarvis", "alexa", ...) \| path to a custom .tflite model |
| `wake_word.phrase` | str | ``hey hermes`` | sherpa: this IS the detected phrase; other engines: cosmetic label (detection is keyed by the model/keyword below) |
| `wake_word.porcupine` | section | `{}` | — |
| `wake_word.porcupine.keyword` | str | ``jarvis`` | built-in keyword ("jarvis", "computer", ...) or path to a custom .ppn |
| `wake_word.profile_routing` | bool | `true` | fresh session on wake vs. continue the current one (detached-spawn: ok — a config key) sherpa only: listen for every wake-enabled profile's phrase and route to it |
| `wake_word.provider` | str | ``auto`` | eligible surface: "auto" (first claimant) \| "cli" \| "tui" \| "gui" PortAudio input device index/name; null = process default auto \| local \| client (desktop streams mic via wake.feed) auto: first platform-supported engine (openwakeword, sherpa, porcupine). Explicit choices stay pinned. Porcupine needs PORCUPINE_ACCESS_KEY. |
| `wake_word.sensitivity` | float | `0.6` | 0.0-1.0 threshold, consistent across engines (higher = stricter) |
| `wake_word.sherpa` | section | `{}` | — |
| `wake_word.sherpa.model_dir` | str | ```` | sherpa-onnx KWS model dir; empty = auto-download the small English zipformer |
| `wake_word.start_new_session` | bool | `true` | fresh session on wake vs. continue the current one (detached-spawn: ok — a config key) |
| `wake_word.surface` | str | ``auto`` | eligible surface: "auto" (first claimant) \| "cli" \| "tui" \| "gui" |

### `web`

| Path | Type | Default | Notes |
|---|---|---|---|
| `web` | section | `{}` | — |
| `web.backend` | str | ```` | shared fallback — applies to both search and extract |
| `web.cache_enabled` | bool | `true` | TTL caching for web_search + web_extract: repeat searches (same query + provider) within the TTL come from an in-process memo; repeat extracts from the cache/web store. Concurrent identical searches coalesce into one vendor request. Only successes cached. |
| `web.cache_exempt_hosts` | list | `[]` | Hosts always fetched live, never from the extract cache (staging deploys, tunnel URLs, preview builds). Entries match exactly, as "*.wildcard", or as a domain suffix ("mysite.dev" also covers "preview.mysite.dev"). localhost/private IPs always exempt. |
| `web.cache_ttl_minutes` | int | `20` | — |
| `web.extract_backend` | str | ```` | shared fallback — applies to both search and extract per-capability override for web_search (e.g. "searxng") per-capability override for web_extract (e.g. "native") |
| `web.extract_char_limit` | int | `15000` | shared fallback — applies to both search and extract per-capability override for web_search (e.g. "searxng") per-capability override for web_extract (e.g. "native") per-page char budget for web_extract; larger pages truncate, full text kept in cache/web |
| `web.keyless_fallback` | bool | `true` | Keyless free-tier ring: with NO web backend configured or keyed, web_search/web_extract rotate round-robin across exa, parallel, firecrawl, keenable public free tiers, failing over on rate limits. Never pre-empts a configured/keyed backend. false = disable. |
| `web.keyless_rescue` | bool | `true` | One-shot rescue: when the chosen/keyed backend fails a call, THAT call retries once on the keyless ring; the next call tries the chosen backend again (no sticky failover). Off when keyless_fallback is false. |
| `web.provider_tier` | dict | `{}` | Per-vendor tier for vendors with both a keyless free endpoint and a keyed paid path (exa, parallel, firecrawl, keenable; tavily is opt-in keyless via `hermes tools`, not a ring member). Set by the `hermes tools` picker. "free" = always anonymous endpoint even with a key; "paid" = always keyed (missing key = error; vendor excluded from the ring); unset = keyed when the key is present, else the ring. |
| `web.search_backend` | str | ```` | shared fallback — applies to both search and extract per-capability override for web_search (e.g. "searxng") |

### `webapp`

| Path | Type | Default | Notes |
|---|---|---|---|
| `webapp` | section | `{}` | gateway/webapp_listener.py |
| `webapp.enabled` | bool | `false` | gateway/webapp_listener.py |
| `webapp.host` | str | ``127.0.0.1`` | gateway/webapp_listener.py |
| `webapp.port` | int | `9120` | gateway/webapp_listener.py |
| `webapp.public_url` | str | ```` | gateway/webapp_listener.py |

### `whatsapp`

| Path | Type | Default | Notes |
|---|---|---|---|
| `whatsapp` | dict | `{}` | — |

### `worktree_min_free_gb`

| Path | Type | Default | Notes |
|---|---|---|---|
| `worktree_min_free_gb` | int | `2` | no new worktree unless its disk keeps this many GB + 2x the checkout free; 0 = off |

### `worktrees`

| Path | Type | Default | Notes |
|---|---|---|---|
| `worktrees` | section | `{}` | no new worktree unless its disk keeps this many GB + 2x the checkout free; 0 = off Stale git worktree lifecycle: the sweep (at `hermes -w` startup, every 6h from the cron ticker, in every repo Hermes made a worktree in) removes clean merged trees idle past their tier (hermes-*/ subagent-* 24h, named 72h) and archives dirty or unpushed ones to refs/hermes/archive/<tree> first (`hermes worktree restore <name>`). Live and Kanban t_<hex> trees are never touched. |
| `worktrees.archive_dirty` | bool | `true` | false = never remove a dirty/unpushed tree (the pre-archive behaviour) |
| `worktrees.archive_max_file_mb` | int | `50` | false = never remove a dirty/unpushed tree (the pre-archive behaviour) Untracked files larger than this (MB) are not archived, so a tree holding one is kept. |
| `worktrees.archive_retention_days` | int | `30` | The sweep deletes archive refs older than this many days. 0 keeps them forever. |
| `worktrees.install_state_retention_days` | int | `14` | installs/<key> of a missing checkout, unused this long, goes; 0 = never |
| `worktrees.max_total_gb` | int | `0` | Optional size budget (GB) for idle trees: past it the oldest idle trees are archived and removed first. Live, young and Kanban trees are never counted or touched. 0 = off. |

### `x_search`

| Path | Type | Default | Notes |
|---|---|---|---|
| `x_search` | section | `{}` | X (Twitter) Search via xAI's x_search Responses tool. Registers when xAI creds exist (SuperGrok OAuth or XAI_API_KEY) AND the toolset is enabled in `hermes tools`. |
| `x_search.model` | str | ``grok-4.5`` | "xai-oauth" \| "xai" \| null (auto: prefers XAI_API_KEY, falls back to OAuth) xAI model for Responses call; any Grok model with x_search access works. |
| `x_search.provider` | null | `null` | "xai-oauth" \| "xai" \| null (auto: prefers XAI_API_KEY, falls back to OAuth) |
| `x_search.reasoning_effort` | null | `null` | "xai-oauth" \| "xai" \| null (auto: prefers XAI_API_KEY, falls back to OAuth) xAI model for Responses call; any Grok model with x_search access works. Optional reasoning effort; null keeps the model default. |
| `x_search.retries` | int | `2` | "xai-oauth" \| "xai" \| null (auto: prefers XAI_API_KEY, falls back to OAuth) xAI model for Responses call; any Grok model with x_search access works. Optional reasoning effort; null keeps the model default. Request timeout in seconds (minimum 30); complex queries take 60-120s. Retries on 5xx / ReadTimeout / ConnectionError (backoff 1.5x attempt s, cap 5s). |
| `x_search.timeout_seconds` | int | `180` | "xai-oauth" \| "xai" \| null (auto: prefers XAI_API_KEY, falls back to OAuth) xAI model for Responses call; any Grok model with x_search access works. Optional reasoning effort; null keeps the model default. Request timeout in seconds (minimum 30); complex queries take 60-120s. |

## Environment variables (`.env`)

From `OPTIONAL_ENV_VARS` — API keys and endpoints read from `~/.hermes/.env` (merged from `environmentFiles` under Nix). UPPER_SNAKE names in `hermes config set` route here automatically.

| Variable | Category | Description | URL |
|---|---|---|---|
| `ACTUAL_API_KEY` |  |  | — |
| `API_SERVER_ENABLED` |  |  | — |
| `API_SERVER_HOST` |  |  | — |
| `API_SERVER_KEY` |  |  | — |
| `API_SERVER_MODEL_NAME` |  |  | — |
| `API_SERVER_PORT` |  |  | — |
| `ARCEEAI_API_KEY` |  |  | — |
| `ARCEE_BASE_URL` |  |  | — |
| `AWS_PROFILE` |  |  | — |
| `AWS_REGION` |  |  | — |
| `AZURE_FOUNDRY_API_KEY` |  |  | — |
| `AZURE_FOUNDRY_BASE_URL` |  |  | — |
| `BLUEBUBBLES_ALLOWED_USERS` |  |  | — |
| `BLUEBUBBLES_ALLOW_ALL_USERS` |  |  | — |
| `BLUEBUBBLES_PASSWORD` |  |  | — |
| `BLUEBUBBLES_SERVER_URL` |  |  | — |
| `BRAVE_SEARCH_API_KEY` |  |  | — |
| `BROWSERBASE_API_KEY` |  |  | — |
| `BROWSERBASE_PROJECT_ID` |  |  | — |
| `BROWSER_USE_API_KEY` |  |  | — |
| `COMMANDCODE_API_KEY` |  |  | — |
| `CONNECTOR_GATEWAY_URL` |  |  | — |
| `DASHSCOPE_API_KEY` |  |  | — |
| `DASHSCOPE_BASE_URL` |  |  | — |
| `DEEPSEEK_API_KEY` |  |  | — |
| `DEEPSEEK_BASE_URL` |  |  | — |
| `DISCORD_ALLOWED_USERS` |  |  | — |
| `DISCORD_BOT_TOKEN` |  |  | — |
| `DISCORD_REPLY_TO_MODE` |  |  | — |
| `ELEVENLABS_API_KEY` |  |  | — |
| `EXA_API_KEY` |  |  | — |
| `FAL_KEY` |  |  | — |
| `FIRECRAWL_API_KEY` |  |  | — |
| `FIRECRAWL_API_URL` |  |  | — |
| `FIRECRAWL_BROWSER_TTL` |  |  | — |
| `FIRECRAWL_GATEWAY_URL` |  |  | — |
| `FIREWORKS_API_KEY` |  |  | — |
| `GATEWAY_ALLOW_ALL_USERS` |  |  | — |
| `GATEWAY_PROXY_KEY` |  |  | — |
| `GATEWAY_PROXY_URL` |  |  | — |
| `GEMINI_API_KEY` |  |  | — |
| `GEMINI_BASE_URL` |  |  | — |
| `GITHUB_TOKEN` |  |  | — |
| `GLM_API_KEY` |  |  | — |
| `GLM_BASE_URL` |  |  | — |
| `GMI_API_KEY` |  |  | — |
| `GMI_BASE_URL` |  |  | — |
| `GOOGLE_API_KEY` |  |  | — |
| `HERMES_ANON_API_SECRET` |  |  | — |
| `HERMES_EPHEMERAL_SYSTEM_PROMPT` |  |  | — |
| `HERMES_PREFILL_MESSAGES_FILE` |  |  | — |
| `HERMES_PROXY_TOKEN` |  |  | — |
| `HERMES_QWEN_BASE_URL` |  |  | — |
| `HF_BASE_URL` |  |  | — |
| `HF_TOKEN` |  |  | — |
| `HINDSIGHT_API_KEY` |  |  | — |
| `HINDSIGHT_API_URL` |  |  | — |
| `HONCHO_API_KEY` |  |  | — |
| `HONCHO_BASE_URL` |  |  | — |
| `IRC_CHANNEL` |  |  | — |
| `IRC_NICKNAME` |  |  | — |
| `IRC_NICKSERV_PASSWORD` |  |  | — |
| `IRC_SERVER` |  |  | — |
| `IRC_SERVER_PASSWORD` |  |  | — |
| `KEENABLE_API_KEY` |  |  | — |
| `KIMI_API_KEY` |  |  | — |
| `KIMI_BASE_URL` |  |  | — |
| `KIMI_CN_API_KEY` |  |  | — |
| `KREA_API_KEY` |  |  | — |
| `LINEAR_API_KEY` |  |  | — |
| `LM_API_KEY` |  |  | — |
| `LM_BASE_URL` |  |  | — |
| `MATRIX_ACCESS_TOKEN` |  |  | — |
| `MATRIX_ALLOWED_USERS` |  |  | — |
| `MATRIX_AUTO_THREAD` |  |  | — |
| `MATRIX_DEVICE_ID` |  |  | — |
| `MATRIX_DM_AUTO_THREAD` |  |  | — |
| `MATRIX_FREE_RESPONSE_ROOMS` |  |  | — |
| `MATRIX_HOMESERVER` |  |  | — |
| `MATRIX_RECOVERY_KEY` |  |  | — |
| `MATRIX_REQUIRE_MENTION` |  |  | — |
| `MATRIX_USER_ID` |  |  | — |
| `MATTERMOST_ALLOWED_USERS` |  |  | — |
| `MATTERMOST_FREE_RESPONSE_CHANNELS` |  |  | — |
| `MATTERMOST_REQUIRE_MENTION` |  |  | — |
| `MATTERMOST_TOKEN` |  |  | — |
| `MATTERMOST_URL` |  |  | — |
| `MEM0_API_KEY` |  |  | — |
| `MINIMAX_API_KEY` |  |  | — |
| `MINIMAX_BASE_URL` |  |  | — |
| `MINIMAX_CN_API_KEY` |  |  | — |
| `MINIMAX_CN_BASE_URL` |  |  | — |
| `MISTRAL_API_KEY` |  |  | — |
| `NOTION_API_KEY` |  |  | — |
| `NOUS_BASE_URL` |  |  | — |
| `NVIDIA_API_KEY` |  |  | — |
| `NVIDIA_BASE_URL` |  |  | — |
| `OLLAMA_API_KEY` |  |  | — |
| `OLLAMA_BASE_URL` |  |  | — |
| `OPENCODE_GO_API_KEY` |  |  | — |
| `OPENCODE_GO_BASE_URL` |  |  | — |
| `OPENCODE_ZEN_API_KEY` |  |  | — |
| `OPENCODE_ZEN_BASE_URL` |  |  | — |
| `OPENROUTER_API_KEY` |  |  | — |
| `OPENVIKING_API_KEY` |  |  | — |
| `OPENVIKING_ENDPOINT` |  |  | — |
| `PARALLEL_API_KEY` |  |  | — |
| `PERPLEXITY_API_KEY` |  |  | — |
| `PORCUPINE_ACCESS_KEY` |  |  | — |
| `SEARXNG_URL` |  |  | — |
| `SLACK_ALLOWED_USERS` |  |  | — |
| `SLACK_APP_TOKEN` |  |  | — |
| `SLACK_BOT_TOKEN` |  |  | — |
| `STEPFUN_API_KEY` |  |  | — |
| `STEPFUN_BASE_URL` |  |  | — |
| `SUDO_PASSWORD` |  |  | — |
| `SUPERMEMORY_API_KEY` |  |  | — |
| `TAVILY_API_KEY` |  |  | — |
| `TELEGRAM_ALLOWED_USERS` |  |  | — |
| `TELEGRAM_BOT_TOKEN` |  |  | — |
| `TELEGRAM_PROXY` |  |  | — |
| `TENOR_API_KEY` |  |  | — |
| `TOOL_GATEWAY_DOMAIN` |  |  | — |
| `TOOL_GATEWAY_SCHEME` |  |  | — |
| `TOOL_GATEWAY_URL` |  |  | — |
| `TOOL_GATEWAY_USER_TOKEN` |  |  | — |
| `UPSTAGE_API_KEY` |  |  | — |
| `UPSTAGE_BASE_URL` |  |  | — |
| `VERTEX_CREDENTIALS_PATH` |  |  | — |
| `VOICE_TOOLS_OPENAI_KEY` |  |  | — |
| `WEBHOOK_ENABLED` |  |  | — |
| `WEBHOOK_PORT` |  |  | — |
| `WEBHOOK_SECRET` |  |  | — |
| `XAI_API_KEY` |  |  | — |
| `XAI_BASE_URL` |  |  | — |
| `XIAOMI_API_KEY` |  |  | — |
| `XIAOMI_BASE_URL` |  |  | — |
| `ZAI_API_KEY` |  |  | — |
| `Z_AI_API_KEY` |  |  | — |
