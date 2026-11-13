# radiance commands for gemma4

[
  # The .rad container, mounted read-only at /models (see RADIANCE_MODELS).
  "--model"
  "/models/gemma4-31b-dense-w4a8g-df2-qkv.rad"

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
  "163840"
  "--num-speculative-tokens"
  "auto"
  # "--max-num-batched-tokens"
  # "8192"
  "--kv-cache-dtype"
  "fp8"

  # f16 recurrent state halves the per-seq state pool (2.32 -> 1.16 GiB);
  # needed to fit 262K context within the 28 GiB cap.
  "--state-cache-dtype"
  "f16"
  "--gpu-headroom-mib"
  "4096"

  # Disallow video / image sending. Allocates more to kvcache
  "--mm-max-patches"
  "0"
]
