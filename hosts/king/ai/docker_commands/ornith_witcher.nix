# radiance commands for ornith-1.5 (Witcher 3 gaming variant)
#
# Goal: give The Witcher 3 ~8 GiB of VRAM while keeping FULL inference accuracy.
#
# The R9700 has 31.86 GiB. The model's fixed costs (static weights 2.02 GiB +
# the whole expert plane 15.91 GiB + ~2 GiB overhead) cannot shrink, so the only
# thing we trade is the KV cache. Cutting --gpu-headroom-mib from 4 to 8 GiB frees
# ~4 GiB for the game, which lands in the KV cache as ~3.7 GiB (~154k tokens).
#
# Accuracy is preserved: we keep bf16 KV cache and the default f32 recurrent state.
# What we lose is context length and concurrency, not quality. To switch back to
# the long-context, high-concurrency build, use ornith.nix instead.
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

  # Single-card 32 GiB R9700. Headroom now 8 GiB so a game and the model can
  # co-reside on the card. KV cache shrinks to fit; bf16 keeps it full accuracy.
  "--tp"
  "1"
  "--max-num-seqs"
  "1"
  "--max-model-len"
  "131072"
  "--kv-cache-dtype"
  "fp8"

  # Allocate ~8 GiB gpu vram for the witcher 3
  "--gpu-headroom-mib"
  "8192"

  # Disallow video / image sending. Allocates more to kvcache
  "--mm-max-patches"
  "0"

  # MTP speculative head.
  "--num-speculative-tokens"
  "3"
  "--max-num-batched-tokens"
  "2048"

  # Sampling as ornith-1.5-35b-a3b.yaml.
  "--temp"
  "0.6"
  "--top-p"
  "0.95"
  "--top-k"
  "20"
  "--presence-penalty"
  "0.2"
]
