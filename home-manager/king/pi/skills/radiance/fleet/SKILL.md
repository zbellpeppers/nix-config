---
name: fleet
description: "Use when editing the radiance fleet YAML on king, testing its chat templates against the live vLLM server, or answering radiance container/conversion questions (rad-convert, --reuse, drafters, checkpoint patches, building our own quant from a recipe). Trigger signals: 'rad_fleet.yaml', 'rad-convert', '--reuse', 'does the container need a checkpoint patch', 'drafter', 'which recipe/quantization', 'docker rad-convert command', 'build a container ourselves', 'calibration corpus', 'w4nl64 vs w6nl64', 'test the chat template', 'jinja template', 'does this template work with <model>', '$CALIB is not set', 'model.safetensors: No such file or directory', 'rad_arch_declare returned unsupported', 'rounding it to nearest', 'port features between chat templates', 'special tokens kill my turn', 'masked template copy', 'chat_template_kwargs', 'kwarg has no effect', 'gpu-headroom', 'kv cache full', 'max-num-batched-tokens', 'is my gpu saturated', 'diagnose mode', 'radiance.yaml', 'draft pass', 'embedder HTTP 400', 'batch exceeds admission limit', 'embeddings 429', 'expert_tiered', 'expert-pin-top', 'startup failed with out of memory', 'radiance logs after restart'."
---

# Radiance fleet config (king)

## When to Use

- Editing the fleet YAML (models, defaults, scheduler, parking/eviction) for the local radiance fleet — `rad_fleet.yaml` is the mounted live config (multi-model); `radiance.yaml` exists in the repo but is unmounted.
- Debugging a radiance config validation error from the running service.
- Reasoning about container conversion (`rad-convert`, recipes, drafters, `--reuse`).

The live fleet file is `~/nix-config/hosts/king/ai/radiance/rad_fleet.yaml`, bind-mounted into the docker container `radiance` at `/etc/radiance/rad_fleet.yaml` (as of 2026-12-13; `radiance.yaml` is NOT mounted — the live config has flip-flopped between the two files, so never trust the skill's file name: verify the mounts first: `docker inspect radiance --format '{{json .Mounts}}' | jq -r '.[] | "\(.Source) -> \(.Destination)"'`). Edits to the repo file are visible to the running container immediately; the live service only picks them up on reload.

**Radiance is purely GPU-bound on the R9700** (user correction) — token generation never touches the CPU scheduler. Don't pitch CPU-side performance work (scx/sched-ext slices, cgroup CPU weights) as speeding up inference; its CPU footprint is tiny bursty glue, and the heavy phases (safetensors→VRAM, rad-convert) are memory/IO bound — `ionice`/`IOWeight` on the load path is the lever there, not core slicing.

## Workflow

1. **Verify schema against source, not docs.** The repo docs (`docs/*.md`) lag the code. A parser error names the failing YAML path; the authoritative schema is `core/fleet/config.cpp` (`k*Keys[]` arrays, reader functions) and `core/fleet/config.h` (struct defaults). When docs and the running binary disagree, shallow-clone the repo into the scratch dir and grep it — do not guess from docs.
2. **Edit the repo file.** `defaults:` keys apply to every model; a model's own keys override them (defaults are the base layer).
3. **Validate before calling it done:**
   ```
   docker exec radiance radiance --config /etc/radiance/radiance.yaml --check
   ```
   (use the mounted config path from step 1's mount check). `--check` is read-only: it parses, prints the resolved models, serves nothing. Never report a config change as done until `--check` exits 0. **`--check` does NOT compute memory budgets** — budget/placement failures (`RAD_E_NOMEM`, "fits in no tier") only surface at engine bring-up (first load / warm-up), so `--check` passing does not prove the model will load.
4. **Apply live only when asked.** Hot reload = `POST /admin/reload` on loopback (container runs `--network=host`, port 8000) or SIGHUP to the container. It drains in-flight requests of any evicted model — a live-service change, so do it only on direct instruction.

## Container conversion (rad-convert)

- **Always pass absolute container paths** (`/models/...`, never `./models/...`). The container's workdir is `/data`; a relative argument resolves against `/data`, not the mount point. The resulting error is misleading: the index lookup misses silently and the tool reports `E ./models/X/model.safetensors: No such file or directory` even when shards + index are all present. Don't rename shards or trust that error at face value — check the path first, and confirm the index (`model.safetensors.index.json` + every shard it names) is intact.
- **Recipes with `$NAME` placeholders refuse to load when the env var is unset**, even if the matching rule would never run (recipe.cpp's `expand()` rejects unset names rather than expanding to empty). A placeholder `-e CALIB=/nonexistent` satisfies the parser — but see the next point before actually converting.
- **`--reuse` compares each rule's canonical options text, `calib=` included.** If the CALIB value differs from the string baked into the source container (e.g. `/nonexistent` vs the original author's path), every gptq weight fails to match and is re-quantized fresh — and with no gram files in the placeholder dir, gptq silently degrades to nearest rounding (`libquant: no calibration ... rounding it to nearest`). Fix: set `CALIB` to the exact string recorded in the source container — recover it from `rad-info --recipe <container>` (the recipe text with `calib=` paths is baked in).
- **Declare at the fleet's context length, not the checkpoint's.** Conversion declares the QSA score plane from `--max-model-len`; the checkpoint's full training context (e.g. 1048576) can blow the budget → `E ...: rad_arch_declare returned unsupported` with "the QSA score plane would be N MiB — lower either". Pass `--max-ctx` matching the fleet entry's `max-model-len` (262144 for the live qwen entry as of 2026-12).
- **Building our own container from a recipe** (recipe-family choice, one-shot
  `docker run` with the rad-convert entrypoint, mmapped-shard memory reality,
  CPU-only calibration + transformers version pin, corpus format): read
  `references/conversion.md` before writing any conversion command.
- **Recipe headers/comments lie; rule lines win.** Verified in 2.6: a `gptq … cd=3
  calib=$CALIB` rule sitting under a comment claiming "round-to-nearest, no GPTQ",
  and a PLE `scale_value` copy-pasted from a different model's ngram table (clips
  ~25× below the target's absmax). Cross-check every constant against the target
  model's own documented value. Recipe filenames also encode the **source
  checkpoint** (bf16 vs FP8 release) — pick the family before pulling anything, or
  the user downloads the wrong 70 GB.
- **Validate with `--plan-only` before any long run**: it's read-only, prints the rule/weight plan and expected GiB, and catches path, recipe, and context errors in seconds. Check `df` headroom against the planned size before launching.
- **Watch the first minutes of a real run via `docker logs`**: `progress 0/N large weights complete` after many minutes + `rounding it to nearest` warnings means reuse missed and it's re-quantizing (wrong and slow — stop it). WIP output-file size is NOT progress. `mtp.*` "matches no weight" warnings are expected when a drafter (DFlash2) replaces the native head.
- **Source access**: upstream is codeberg.org/StillDeadcode/radiance; if it's down (504), community GitHub mirrors exist (e.g. `github.com/neilzhao-piee/radiance`) — usable for grepping parser behavior, but treat line numbers as mirror-dependent.

## Testing chat templates against the live server

Templates live in `hosts/king/ai/radiance/templates/`. To check whether one works for a
model, probe the OpenAI-compatible API on 127.0.0.1:8000 (`/v1/chat/completions`): plain
chat, single tool call, multi-turn tool result, thinking on/off. First-line tool: run
`hosts/king/ai/radiance/tests/chat_template_battery.py` (README beside it) — a 12-probe
battery with automated checks and a masking contract (all records masked; raw response
bodies never written) — before hand-rolling probes; for template A/B, per-probe
`prompt_tokens` in the jsonl is the render signature. **Auth**: requests need
`Authorization: Bearer` — the key lives at `/run/agenix/radiance_api_key` (unauthenticated
requests 401; verified on `/v1/embeddings` — `qwen3-embed`, 2560-dim, Dec 2026). In bash,
inline `$(cat /run/agenix/radiance_api_key)` at the point of use (curl header) rather than
`KEY=$(cat …)` — the assignment form gets masked by the harness.

**Full detail in `references/template-testing.md`** — probe lessons, kwarg wiring, jinja2
smoke harness, and the radioactive-template authoring pipeline (masking, generator builds,
token parity, esc x marker interaction). Core rules:

- **Special tokens and think markers are "radioactive" to the agent**: reproducing token
  syntax or plain-text think markers in output gets them stripped or treated as generation
  terminators — agent turns die silently mid-task. Never read a template raw: masked copy ->
  verify inertness -> read the masked copy; report token NAMES only. Builds go through a
  generator script with asserted anchors + token-parity checks. See the reference.
- **Confirm the target model name with the user first** (served set != intended target);
  **keep probes short** (small `max_tokens`, short timeout — a 180 s reasoning probe is too long).
- **Thinking defaults to on** (`enable_thinking` defaults true): reasoning can eat the entire
  `max_tokens` budget -> `finish_reason: "length"` with `tool_calls: null` is a budget
  artifact, not a broken template. To probe tools, disable thinking with
  `chat_template_kwargs: {"enable_thinking": false}` — not inline markers.
- **`/v1/embeddings` refuses batches above the admission cap (48 observed) as a whole**:
  HTTP 400; single-prompt requests unaffected. Chunk client-side; retry transient 429
  admission-queue-full. True rejection reasons are in `docker logs radiance` (`refused` lines).
- **Custom template kwargs ride inside `chat_template_kwargs`**, never at top level —
  radiance's parser silently drops unknown top-level fields (only `reasoning_effort`/
  `reasoning`/`thinking` are special-cased, `core/server/oai.cpp` `parse_thinking`). A
  "failed" template feature may be a request-wiring bug, not a jinja bug.
- **`override-chat-template` on a production entry is fine** (an earlier theory blamed the
  override; the base model was the problem). But a live template test on the model pi itself
  serves rewrites the agent's own chat template mid-session — prefer a scratch entry or a
  direct API probe; explicit go-ahead; remove the override + reload when done.
- **jinja2 smoke tests**: base `python3` has no jinja2 — use `nix shell --impure --expr
  'with import <nixpkgs> {}; python3.withPackages (ps: [ps.jinja2])' -c python3 <test>`;
  strip `{%- generation -%}`/`{%- endgeneration -%}` tags in the harness.

## Memory & VRAM capacity tuning

Source-verified against the radiance repo source. **Full bullet set in
`references/capacity.md`** (gpu-headroom <-> KV cache, batched-tokens arena + embedding input
cap, expert_tiered / host-pool tiering, expert-pin-top no-op, ngram-placement disk vs ram,
checkpoint-policy/slots, state-cache f16, prefill diagnose + room-gate, /admin/reload drains
in-flight requests).

- **The startup log's `kv:` line is the capacity signal** — it prints the KV cache as a % of
  worst case (`max-num-seqs` x `max-model-len` tokens). The request log is a different thing;
  don't answer capacity questions from it. Headroom trims and chunk-size changes show up
  there after reload — verify the % moved (e.g. 88% -> 100%).

## Tool & environment one-offs on king

- **Find where a running download/clone is writing**: `ps -eo pid,etime,args | rg
  'git clone|hf|huggingface'`, then `readlink /proc/<pid>/cwd` — the URL in `args`
  plus the cwd is what actually lands on disk (catches the user pulling the wrong
  checkpoint before 70 GB finishes).
- **`nix shell nixpkgs#python3Packages.<pkg> -c python3` often can't import the
  package** — the shell's `python3` is a different interpreter build than the
  package's (observed: pyarrow invisible under `python3` from the same nix shell).
  Use `python3.withPackages (ps: [ ps.<pkg> ])` for an exact match, or reach for a
  non-python tool that does the job (duckdb handled the JSONL→parquet conversion and
  schema check in two SQL statements).
- **`nix eval --raw nixpkgs#<pkg>` can print a store path that doesn't exist yet**
  (eval doesn't realize it). To inspect a package's contents, build it:
  `nix build --no-link --print-out-paths nixpkgs#<pkg>`.
- **A tool's docs version pin may not exist in nixpkgs, and the packaged version may
  lack the feature.** Docs pinned transformers 5.26.0; nixpkgs' 5.22.1 had no
  `qwen4_moe` architecture at all. Check capability by listing the built package's
  contents, then pin with a `venv --system-site-packages` over nix torch +
  `pip install <pkg>==<pinned>`.
- **The radiance container image is minimal** — no `rg` inside (`sh: rg: not found`); use `grep`/`strings` via `docker exec`, with absolute paths (`/opt/radiance/bin/radiance`). Some exec contexts lack even `ls` on PATH.
- **Radiance log archaeology**: `docker logs` covers only the current container
  lifetime — a container recreate (nixos rebuild / daemon restart) erases the
  failed boots you most want. The container's stdout goes through the systemd
  unit `docker-radiance-start`, so journalctl keeps every boot:
  `journalctl -t docker-radiance-start --since "..."`, filter by PID for one
  boot. Grep gotcha: `oom` matches `headroom` — use `NOMEM|out of memory|E\[`.

## Pitfalls

- **`scripts/qwen4_35b_calibrate.py --device cuda` is broken on king** (found the hard way, Dec 2026): `collect_on_gpu` does `layer.to(device)` → forward → `layer.cpu()` per layer, re-materializing each layer into **anonymous RAM** — ~88 GB anon over 40 layers on a 61 GB machine — and the ROCm SVM path faulted (`amdgpu_hmm_range_get_pages` in the kernel log) around trunk layer 5. Use the docs-validated `--device cpu` path (weights stay mmap'd/reclaimable); `--threads` should match the core count (32 on the 7950X).

- The docs' scalar `park: ram|disk|unload` does not exist in source — `park:` is a mapping, and the scalar form fails with `<path>.park must be a mapping of keys`. Real keys and semantics: `references/fleet-config.md`.
- `rad-convert --reuse` only changes **how target weights are produced** (copied from an existing container instead of converted from HuggingFace; just the drafter's weights get written). It does **not** skip container-recognition requirements: arch remaps live in `meta_from_config_json()` — the container-format loader — which both `rad-convert --reuse` and `rad serve` hit. So a checkpoint/arch patch (e.g. `qwen4moe` → `qwen4exp`) is still required with reuse. "Reusing the container" never removes the need for loader-side patches.
