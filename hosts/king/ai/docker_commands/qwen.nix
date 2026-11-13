# radiance commands for qwen3.8

[
  # The .rad container, mounted read-only at /models (see RADIANCE_MODELS).
  "--model"
  "/models/qwen3.8-27b-mxfp4.rad"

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
  "2"
  "--max-model-len"
  "196608"
  "--kv-cache-dtype"
  "fp8"
  # f16 recurrent state halves the per-seq state pool (2.32 -> 1.16 GiB);
  # needed to fit long context within the 28 GiB cap.
  "--state-cache-dtype"
  "f16"
  # Token embedding (2.37 GiB) resident in VRAM instead of being streamed
  # over PCIe on every decode step; the saved bandwidth is the point.
  "--embedding-placement"
  "vram"
  "--gpu-headroom-mib"
  "4096"

  # Disallow video / image sending. Allocates more to kvcache
  "--mm-max-patches"
  "0"

  # Lossy but speeds up prefill time - great for long contexts
  "--attn-prefill-fp8"
  "both"
]
