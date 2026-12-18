# Self-conversion on king (rad-convert + calibration)

Source-verified notes for building a container from a checkpoint ourselves
instead of pulling someone else's. Learned 2026-12 (Radiance 2.6, Qwen4-35B-A3B).

## 1. Pick the recipe family BEFORE pulling anything

Recipe filenames encode the **source checkpoint**, not just the quant:

| family | source |
|---|---|
| `qwen4-35b-a3b-*` | bf16 release |
| `qwen4moe35b-*-hc8m` / `-gptq` (no `-v2`) | FP8 block-128 release (experts already fp8 → double quantization) |
| `qwen4moe35b-*-v2` | bf16 release (header says so verbatim) |
| `qwen4exp-*` | a *different* model entirely (Flash-Next) |

- `-gptq` rules need `$CALIB`; `-hc8m`/`rtn` rules are data-free. No corpus → the
  data-free variant, or produce Grams yourself (below).
- **Header comments lie more often than the rule lines.** Two real defects found in
  2.6: a `gptq … cd=3 calib=$CALIB` rule under a comment claiming "round-to-nearest,
  no GPTQ, no coordinate descent" (stale comment; rules dominate), and a PLE
  `scale_value=1.99317932128906e-4` copy-pasted from another model's ngram table
  (clips ~25× below the target's absmax). Cross-check every magic constant against
  the target model's own documented value before trusting a recipe.

## 2. rad-convert runs in docker, one-shot

The serving container mounts only `/models` (ro, from `/var/lib/ai-models`), the
fleet yaml and templates. **You cannot add bind mounts to a running container** —
run a throwaway container from the same image:

```sh
docker run --rm \
  --device /dev/kfd --device /dev/dri \
  --group-add 303 --group-add 26 \
  --ulimit memlock=-1 --security-opt seccomp=unconfined \
  -v "$HOME/projects/rad-convert/models:/models:ro" \
  -v "$HOME/projects/radiance/data/recipes:/recipes:ro" \
  -v "$HOME/projects/rad-convert/out:/out" \
  --entrypoint /opt/radiance/bin/rad-convert \
  stilldeadcode/radiance:latest \
  /models/<ckpt-dir> --recipe /recipes/<recipe>.recipe \
  --kernels libr4d:libavx:libref --max-ctx <fleet max-model-len> \
  --max-spec 3 --kv-cache-dtype i8 --plan-only -o /out/<name>.rad
```

- The image ships `/opt/radiance/bin/rad-convert` but **no recipes** (`/data/recipes`
  is empty) → always bind-mount the repo recipe dir and pass absolute `/recipes/...`.
- Device/group/memlock/seccomp flags mirror `hosts/king/ai/default.nix`'s serving
  container; HIP needs them or the card is invisible.
- **Never `--gpus`** — it is the NVIDIA/CDI mechanism; on this AMD box it fails at
  docker-start with `failed to discover GPU vendor from CDI: no known GPU vendor
  found`. GPU access is the `--device /dev/kfd --device /dev/dri` passthrough in the
  template above (AQL backend then sees gfx1201/gfx1036).
- `--plan-only` is the smoke test *and* the disk check (it prints expected output GiB).

## 3. Memory / disk reality

`core/format/safetensors.h`: "Shards are mmapped, not copied." Quantization is
per-tensor and the big PLE ngram table streams (which is why its recipe scale is
pre-measured over all shards). So a ~70 GB bf16 checkpoint does **not** need to fit
in 61 GB of RAM — page cache balloons toward the model size and is reclaimable.
Disk is the constraint: input + output (e.g. 70 GB in, ~45–50 GB out).

## 4. Calibration environment on king

- **CPU-only.** nixpkgs torch is CUDA-built and cannot see the R9700, so the
  calibration script's `--device cuda` is unavailable. Conversion is the step that
  can use the card.
- **Version-pin transformers.** The docs pinned 5.26.0 while nixpkgs shipped
  5.22.1, which has no `qwen4_moe` architecture at all. Verify by building and
  listing the model dir (a bare `nix eval --raw` of the package can return a store
  path that isn't built):
  `nix build --no-link --print-out-paths nixpkgs#python3Packages.transformers` then
  `find <path> -path '*transformers/models' -type d | head -1` and `ls | rg -i qwen`.
- Pin via venv over nix torch:
  `nix shell nixpkgs#python3 nixpkgs#python3Packages.torch -c python3 -m venv --system-site-packages <venv>`
  then `<venv>/bin/pip install transformers==<pinned>`.

## 5. Calibration corpus

- **Check whether the model/recipe author publishes one** before improvising:
  `https://huggingface.co/api/datasets?search=<term>` and
  `https://huggingface.co/api/models?author=<author>`. For Qwen4/radiance that found
  `StillDeadcode/qwen3.8-27b-quant-challenge` — the radiance author's own calib split
  (10.26M tokens / 4,789 docs, categories incl. code, agentic, tools, chat, math).
- **Volume barely matters; sequence count does.** The calibrate script shuffles docs
  by seed and takes only the **first `--length` tokens of each doc**, so
  `--sequences N` (distinct docs sampled) is the knob, not corpus size.
- Format: script wants **one parquet with a `messages` column** (list of
  `{role, content}`). A JSONL of pre-rendered prompts converts fine by wrapping each
  as a single user message. `pyarrow` in a nix shell is unreliable (see SKILL.md);
  duckdb does it and verifies the schema in one place:

```sh
duckdb -c "COPY (SELECT [{'role':'user','content':prompt}] AS messages
               FROM read_json('calib.jsonl', format='newline_delimited',
                              columns={prompt:'VARCHAR'}))
           TO 'calib.parquet' (FORMAT PARQUET);"
duckdb -c "DESCRIBE SELECT * FROM 'calib.parquet';"   # expect messages STRUCT(role,content)[]
```

## 6. Handing a long procedure to the user

When a step requires stopping the service that serves the agent's own model
(`docker-radiance.service`), the agent session dies mid-run. Write a
`RUNBOOK.md` next to the working dirs: one command per step, an explicit wait/time
estimate per step, and a marker on the step that kills the session. Steps that
don't touch serving (venv, corpus, `--plan-only`) can run while it stays up.

## 7. Plugin declare gates (verified 2.9.0, 2026-12-13)

The arch plugin's `declare()` early-returns are the authority on required flags — read
the plugin's `RAD_ARCH_PLUGIN(...)` claims and the first ~100 lines of `declare()`
before the first run; `--plan-only` surfaces a violation in seconds.

- **qwen3_embed FFN IQ8R from a bf16 checkpoint**: `--set
  quantization_config.quant_method=w8a8_ffn_fwht128` (the kernel's `kQuantIq8r`) is
  required. Without it the descriptor is empty → the kernel declares bf16 FFN inputs →
  the recipe's int8 weights fail: `'blk.0.gate_up.weight' is an int8 weight and its
  input lacks the int8 code pair … (the model declared its input before learning the
  trunk is int8)` → RAD_E_DTYPE. rad-convert re-derives the descriptor from `--set`
  and bakes it into the container, so serve-time declare matches too. Measured:
  Qwen3-Embedding-4B → 5.4 GB.
- **nemotron35_embed** (Nemotron-3.5-Embed-1B/8B): no recipe — the plugin rejects a
  non-empty quant descriptor. `--max-spec 0` is mandatory (rejects drafting: `serves
  BF16 at TP1, without drafting`). `--max-ctx` must be ≤ 32768: the checkpoint
  declares 262144 training context and rad-convert defaults to that, tripping the
  plugin cap. Config gates: model_type mistral3 + text_config.model_type ministral3 +
  is_causal false + silu + rope beta/original_max_position_embeddings present. 1B →
  2.90 GiB bf16 (plan-only verified).