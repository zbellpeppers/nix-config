---
name: radiance-fleet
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

Templates live in `hosts/king/ai/radiance/templates/`. To check whether one
works for a model, probe the OpenAI-compatible API on 127.0.0.1:8000
(`/v1/chat/completions`): plain chat, single tool call, multi-turn tool
result, thinking on/off. **Auth**: requests need `Authorization: Bearer` —
the key lives at `/run/agenix/radiance_api_key` (unauthenticated requests
401; verified on `/v1/embeddings` — `qwen3-embed`, 2560-dim, Dec 2026). In
bash, inline `$(cat /run/agenix/radiance_api_key)` at the point of use
(curl header) rather than `KEY=$(cat …)` — the assignment form gets masked
by the harness (ai-memory `gotchas/pi-harness-tool-quirks.md`). Lessons:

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
  **not** inline markers like `<|think_off|>`: the template's marker scan
  can miss a user-role message, and the marker then leaks a sentence of
  reasoning into the output.
- **Special tokens and think markers are "radioactive" to the agent** (user
  correction, Dec 2026): reproducing `<|...|>` special tokens or the plain-text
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

## Memory & VRAM capacity tuning

Source-verified against the radiance repo source.

- **The startup log's `kv:` line is the capacity signal** — it prints the KV
  cache as a % of worst case (`max-num-seqs` × `max-model-len` tokens). The
  request log is a different thing (cache hit rates); don't answer capacity
  questions from it. Headroom trims and chunk-size changes show up there after
  reload — verify the % moved (e.g. 88% → 100%).
- **`gpu-headroom-mib` is 1:1 into the KV cache** (2048→1024 frees ~1 GiB).
  Caveat: the card also drives the COSMIC desktop — compositor draw eats the
  margin; stutter under load is the signal to restore headroom.
- **`max-num-batched-tokens` scales the activation arena near-linearly**
  (arena size in the startup log; the budget error text says "the arena scales
  with it"). Lowering 4096→2048 frees ~1 GiB for KV; it costs only cold-prefill
  TTFT — idle decode is unchanged, and with a warm prefix cache agent workloads
  barely notice. Raising it costs VRAM 1:1 — user vetoed raising it (VRAM-bound
  box).
- **It doubles as the `/v1/embeddings` input cap** (`Config::max_tok` →
  `IEmbedder::max_input`; `engine_server.cpp:401`, `config.cpp:706`): an embedder
  entry sized too low rejects anything over it (`input N tokens, more than the
  embedding input limit of M` / `context_length_exceeded`) — 2026-12-13 a nemotron
  re-embed at 2048 rejected 6 ai-memory pages (longest 4164). Size it to the
  longest page/content you embed, not just the arena.
- **`draft pass -N at X token(s)` log lines are the drafter's speculation window, not the batch budget** — they never move when you change `max-num-batched-tokens` (the window comes from `draft-window: adaptive` / speculative-token settings). To confirm a config edit took effect, read the startup log's resolved-flag echo (`I   --max-num-batched-tokens  2048  [models.qwen.max-num-batched-tokens]`) or the activation-arena size — not the draft-pass lines.
- **`checkpoint-policy: tip-only` alone saves nothing** when `checkpoint-slots`
  is set explicitly: the store allocates slots × per-slot bytes in pinned host
  RAM regardless of policy; the policy only changes retention within the fixed
  slots. To save RAM, use `checkpoint-slots: auto` or a lower count first.
  Fewer retained snapshots also slow prefix-resume (source carries a measured
  regression: 424–521 t/s vs 738–754).
- **`state-cache-dtype: f16`** halves recurrent-state memory (host RAM, not the
  i8 KV pool); the plugin must declare `state_f16_ok` or startup is refused.
  No published loss numbers — the only honest measurement is the built-in KLD
  harness: `kld-record: DIR` (baseline) then `kld-ref: DIR` + f16; both modes
  are prefill-only, no serving.
- **Prefill saturation A/B**: `diagnose: <dir>` + `diagnose-runs: N` runs a
  fixed prefill sweep instead of serving and reports tokens/s with
  run-to-run `spread_pct`; add `deterministic: true` for a rigorous A/B. It
  takes the model off the API for the duration — the user must drive the
  edit/reload/revert loop.
- **`prefill-room-gate: on`** admits a prompt only when it fits idle, avoiding
  mid-prefill preemption → full recompute (matters at `max-num-seqs: 2` with
  full-length context).
- **`ngram-placement: ram` is a full pinned copy, not a move**: at load the
  engine locks a copy of the WHOLE table (`ngram_copy_card` — "a pinned copy in
  RAM the card reads in place, made at load"); the 38 GiB PLE table OOMed system
  RAM with `ram` on this box. `disk`: the host gather reads the container through
  io_uring — the container must run `seccomp=unconfined` (verified on king) or
  reads fall back to synchronous pread ("the model starts and serves, the n-gram
  reads are slower"); with page cache, hot rows read at RAM speed anyway
  (reclaimable, unlike pinned). king verdict: keep `disk` (19.07 GiB table on the
  current qwen container); `ram` only if the gather shows as host gap between
  steps and RAM headroom exists to spare.
- **`POST /admin/reload` drains in-flight requests.** If the agent session is
  running on the model being reloaded, firing it can kill the agent's own turn
  mid-reply — never fire it mid-turn on that model; hand the command to the
  user instead.
- **`placement: expert_tiered` requires a declared home for EVERY expert unit**
  (source-verified Dec 2026, `core/place/planner.cpp`): VRAM → pinned host pool
  (`host-pool-mib`, per-model; **unset = 0 room for experts** — the pool's only
  bytes are the forced embedding/tower placements) → file tier (`weights-disk-tier`,
  an engine flag; the fleet's `memory: disk-tier:` is for PARKED MODEL COPIES, a
  different knob). Overflow with no home = `fits in no tier` → `RAD_E_NOMEM` →
  `E model X: not loaded: startup failed with out of memory`. The same VRAM
  shortfall under `all_vram` is only the startup warning "leaves the experts N,
  short of the M the pinned host pool cannot hold" — advisory, not fatal.
  Rule of thumb: `all_vram` when the expert plane fits beside KV; `expert_tiered`
  + `host-pool-mib` when it doesn't and cold experts may stream over PCIe; `layer_offload` for dense.
- **`expert-pin-top` is a no-op on an all-zero activation profile**: startup log
  `--expert-pin-top 0.2 pins 0 of N routed experts resident (share above 0)`.
  It needs a container profile with non-zero shares (or `--expert-profile`);
  pinning only marks already-resident experts unmovable — it never creates VRAM.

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
