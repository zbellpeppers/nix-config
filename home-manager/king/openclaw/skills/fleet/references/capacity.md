# Memory & VRAM capacity tuning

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

