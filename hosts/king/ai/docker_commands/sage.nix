# radiance commands for ornith-1.5

[
  # The .rad container, mounted read-only at /models (see RADIANCE_MODELS).
  "--model"
  "/models/sage-a1.5-mxfp4-df2.rad"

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

  # Single-card 32 GiB R9700; --gpu-headroom-mib keeps the total claim at
  # ~27.9 GiB so a game and the model can co-reside on the card.
  "--tp"
  "1"
  "--max-num-seqs"
  "8"
  "--max-model-len"
  "196608"
  "--kv-cache-dtype"
  "fp8"
  # Token embedding on vram
  "--embedding-placement"
  "vram"

  # Allocate gpu vram for gaming
  "--gpu-headroom-mib"
  "4096"

  # Disallow video / image sending. Allocates more to kvcache
  "--mm-max-patches"
  "0"

  # Pull spec tokens from model
  "--num-speculative-tokens"
  "auto"

  "--max-num-batched-tokens"
  "4096"

  # Default chat template settings
  "--temp"
  "1.0"
  "--top-p"
  "0.95"
  "--top-k"
  "20"
  "--presence-penalty"
  "1.0"

  # Lossy but speeds up prefill time - great for long contexts
  "--attn-prefill-fp8"
  "both"
]
