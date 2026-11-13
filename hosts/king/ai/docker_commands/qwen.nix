# radiance commands for qwen3.8

[
  # The .rad container, mounted read-only at /models (see RADIANCE_MODELS).
  "--model"
  "/models/qwen3.8-27b-mxfp4.rad"

  # Set discoverable model name
  "--served-model-name"
  "radiance"

  # Checks for the named variable as a env and replaces it
  # "--api-key-env"
  # "VLLM_API_KEY"

  # Override default chat template with mine
  "--override-chat-template"
  "/chat-templates/default.jinja"

  # Bind to all interfaces on the host-mapped port.
  "--host"
  "0.0.0.0"
  "--port"
  "8000"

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
