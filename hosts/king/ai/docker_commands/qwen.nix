# radiance commands for qwen3.8

[
  # The .rad container, mounted read-only at /models (see RADIANCE_MODELS).
  "--model"
  "/models/qwen3.8-27b-mxfp4.rad"

  # Single-card, 20 GiB (runs on one GPU).
  "--tp"
  "1"
  "--max-num-seqs"
  "32"
  "--max-model-len"
  "196608"
  "--kv-cache-dtype"
  "fp8"
]
