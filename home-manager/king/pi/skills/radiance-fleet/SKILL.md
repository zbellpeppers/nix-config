---
name: radiance-fleet
description: "Use when editing the radiance fleet YAML on king, testing its chat templates against the live vLLM server, or answering radiance container/conversion questions (rad-convert, --reuse, drafters, checkpoint patches). Trigger signals: 'rad_fleet.yaml', 'rad-convert', '--reuse', 'does the container need a checkpoint patch', 'drafter', 'test the chat template', 'jinja template', 'does this template work with <model>'."
---

# Radiance fleet config (king)

## When to Use

- Editing `rad_fleet.yaml` (models, defaults, scheduler, parking/eviction) for the local radiance fleet.
- Debugging a radiance config validation error from the running service.
- Reasoning about container conversion (`rad-convert`, recipes, drafters, `--reuse`).

The fleet file is `~/nix-config/hosts/king/ai/radiance/rad_fleet.yaml`, bind-mounted read-only into the docker container `radiance` at `/etc/radiance/rad_fleet.yaml` (see `hosts/king/ai/default.nix`). Edits to the repo file are visible to the running container immediately; the live service only picks them up on reload.

## Workflow

1. **Verify schema against source, not docs.** The repo docs (`docs/*.md`) lag the code. A parser error names the failing YAML path; the authoritative schema is `core/fleet/config.cpp` (`k*Keys[]` arrays, reader functions) and `core/fleet/config.h` (struct defaults). When docs and the running binary disagree, shallow-clone the repo into the scratch dir and grep it — do not guess from docs.
2. **Edit the repo file.** `defaults:` keys apply to every model; a model's own keys override them (defaults are the base layer).
3. **Validate before calling it done:**
   ```
   docker exec radiance radiance --config /etc/radiance/rad_fleet.yaml --check
   ```
   `--check` is read-only: it parses, prints the resolved models, serves nothing. Never report a config change as done until `--check` exits 0.
4. **Apply live only when asked.** Hot reload = `POST /admin/reload` on loopback (container runs `--network=host`, port 8000) or SIGHUP to the container. It drains in-flight requests of any evicted model — a live-service change, so do it only on direct instruction.

## Testing chat templates against the live server

Templates live in `hosts/king/ai/radiance/templates/`. To check whether one
works for a model, probe the OpenAI-compatible API on 127.0.0.1:8000
(`/v1/chat/completions`): plain chat, single tool call, multi-turn tool
result, thinking on/off. Lessons:

- **Confirm the target model name with the user first.** `/v1/models` lists
  served IDs, but served set ≠ intended target (user correction: "the model
  is `qwen`, not `qwen4`").
- **Keep probes short**: small `max_tokens`, short timeout — a 180 s timeout
  on a reasoning probe is too long (user flagged it).
- **Thinking defaults to on** (`enable_thinking` defaults true in these
  templates): reasoning can eat the entire `max_tokens` budget →
  `finish_reason: "length"` with `tool_calls: null` — that's a budget
  artifact, not a broken template.
- To probe tools, disable thinking with
  `chat_template_kwargs: {"enable_thinking": false}` in the request —
  **not** inline markers like `<|think_off|>`: the template's marker scan
  can miss a user-role message, and the marker then leaks a sentence of
  reasoning into the output.
- **Don't leave a test template wired into a production model.** A
  model's `override-chat-template` pointing at an experimental jinja file
  made `/v1/chat/completions` reject that model (user-observed; the
  qwen/qwen4 entries carried `override-chat-template: /
  chat-templates/qwen4_new.jinja` and were reverted by deleting the key,
  falling back to the model's bundled template). When a radiance model
  misbehaves after a fleet edit, check `override-chat-template` on its
  entry first; test candidate templates on a scratch entry, and remove the
  override as soon as it misbehaves.

## Pitfalls

- The docs' scalar `park: ram|disk|unload` does not exist in source — `park:` is a mapping, and the scalar form fails with `<path>.park must be a mapping of keys`. Real keys and semantics: `references/fleet-config.md`.
- `rad-convert --reuse` only changes **how target weights are produced** (copied from an existing container instead of converted from HuggingFace; just the drafter's weights get written). It does **not** skip container-recognition requirements: arch remaps live in `meta_from_config_json()` — the container-format loader — which both `rad-convert --reuse` and `rad serve` hit. So a checkpoint/arch patch (e.g. `qwen4moe` → `qwen4exp`) is still required with reuse. "Reusing the container" never removes the need for loader-side patches.
