# radiance commands for gemma4

[
  # The .rad container, mounted read-only at /models (see RADIANCE_MODELS).
  "--model"
  "/models/gemma4-31b-dense-w4a8-df.rad"

  # Set discoverable model name
  "--served-model-name"
  "radiance"

  # Checks for the named variable as a env and replaces it
  "--api-key-env"
  "VLLM_API_KEY"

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
  "8"
  "--max-model-len"
  "196608"
  "--kv-cache-dtype"
  "fp8"
]
