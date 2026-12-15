# radiance chat-template tests

Live-API test batteries for the fleet's chat templates. These hit the running
server (127.0.0.1:8000) — they do not touch the fleet config.

## chat_template_battery.py

12-probe battery against `/v1/chat/completions` (default model `qwen`):
plain chat, system prompt, multi-turn history recall, thinking on/off
(`enable_thinking` via `chat_template_kwargs`), single/parallel tool calls,
tool-result continuation, unicode echo, code fences, mid-context needle,
exact arithmetic.

```
python3 chat_template_battery.py [--model qwen] [--base-url http://127.0.0.1:8000] [--outdir DIR]
```

- Auth: reads `/run/agenix/radiance_api_key` (never printed).
- Output: `responses.jsonl` + `transcript.md` per run; default outdir is
  `/tmp/agents/radiance-tmpl-battery/runs/<UTC ts>` (scratch — swept after
  1d idle). Pass `--outdir` to keep a run deliberately.
- Exit code: 1 if any probe FAILs.

### Masking contract (read before touching output)

Raw special tokens and think markers are radioactive to agent sessions —
reproducing them in output strips them or kills generation mid-turn. The
battery therefore masks every recorded string (token delimiters rewritten to
`<<NAME>>`, names are safe ASCII); automated scans run on raw text but only
counts and codepoints are ever recorded. Raw response bodies are never
written to disk. Never `cat` unmasked server output into an agent session;
if you must inspect raw output, do it in your own shell, deliberately.

### Checks

Per probe: `finish_reason` sanity (`length` is WARN — with thinking on by
default, reasoning eats the budget), raw-token-delimiter count (FAIL),
invisible-character scan incl. ZWSP (WARN), system-prompt leak (WARN), and
a per-probe expected outcome (FAIL).

### A/B workflow

`prompt_tokens` per probe in the jsonl is the template-rendering signature.
Swap `override-chat-template` in `rad_fleet.yaml`, reload the fleet, rerun,
and diff token counts / finish reasons / latency per probe — template
regressions usually show up there before they show up in prose. Reload
caveats (drains in-flight requests; never fire mid-turn while an agent runs
on the model being reloaded): fleet skill `radiance/fleet`.

### Adding probes

Append a dict to `PROBES`: `id`, `purpose`, `max_tokens`, `messages`, and an
`expect(rec)` lambda; optional `system`, `tools`, `chat_template_kwargs`, and
`check_args(rec)` for secondary assertions (e.g. tool-call arguments). Keep
`max_tokens` generous (≥512) on probes that leave thinking on: reasoning
consumes the whole budget otherwise (`finish_reason: length`, empty content —
a budget artifact, not a template bug).
