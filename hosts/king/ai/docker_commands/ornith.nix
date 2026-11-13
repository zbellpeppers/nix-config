# radiance commands for ornith-1.5

[
  # The .rad container, mounted read-only at /models (see RADIANCE_MODELS).
  "--model"
  "/models/ornith-1.5-35b-a3b-w4a8.rad"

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
  # Token embedding (2.37 GiB) resident in VRAM instead of being streamed
  # over PCIe on every decode step.
  "--embedding-placement"
  "vram"

  # Allocate gpu vram for gaming
  "--gpu-headroom-mib"
  "4096"

  # Disallow video / image sending. Allocates more to kvcache
  "--mm-max-patches"
  "0"

  # MTP speculative head.
  "--num-speculative-tokens"
  "3"
  "--max-num-batched-tokens"
  "4096"

  # Sampling as ornith-1.5-35b-a3b.yaml.
  "--temp"
  "0.6"
  "--top-p"
  "0.95"
  "--top-k"
  "20"
  "--presence-penalty"
  "0.4" # Adjusted up from 0.2 as ornith was getting stuck in repeating cycles

  # Lossy but speeds up prefill time - great for long contexts
  "--attn-prefill-fp8"
  "both"
]
