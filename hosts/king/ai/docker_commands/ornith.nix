# radiance commands for ornith-1.5

[
  # The .rad container, mounted read-only at /models (see RADIANCE_MODELS).
  "--model"
  "/models/ornith-1.5-35b-a3b-w4a8.rad"

  # Single-card, 20 GiB (runs on one GPU).
  "--tp"
  "1"
  "--max-num-seqs"
  "8"
  "--max-model-len"
  "196608"
  "--kv-cache-dtype"
  "fp8"

  # MTP speculative head.
  "--num-speculative-tokens"
  "3"
  "--max-num-batched-tokens"
  "2048"

  # Sampling as ornith-1.5-35b-a3b.yaml.
  "--temp"
  "1.0"
  "--top-p"
  "0.95"
  "--top-k"
  "20"
  "--presence-penalty"
  "1.5"
]
