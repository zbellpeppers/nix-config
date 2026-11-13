# radiance commands for ornith-1.5-35b-a3b-w4a8.
#
# Mirrors the `command:` block of the radiance-ornith-1.5-35b-a3b-w4a8
# docker-compose service. Flat list of strings, exactly as the
# oci-containers module passes it to `docker run`.
#
#   --model /models/ornith-1.5-35b-a3b-w4a8.rad
#   --host 0.0.0.0 --port ${PORT:-8000} --api-key-env VLLM_API_KEY
#   --tp 1 --max-num-seqs 8 --max-model-len 262144 --kv-cache-dtype fp8
#   --num-speculative-tokens 3 --max-num-batched-tokens 2048
#   --temp 1.0 --top-p 0.95 --top-k 20 --presence-penalty 1.5

[
  # The .rad container, mounted read-only at /models (see RADIANCE_MODELS).
  "--model"
  "/models/ornith-1.5-35b-a3b-w4a8.rad"

  # Set discoverable model name
  "--served-model-name"
  "radiance"

  # Bind to all interfaces on the host-mapped port.
  "--host"
  "0.0.0.0"
  "--port"
  "8000"

  # --api-key-env names the environment variable that holds the API key.
  # The key itself is injected via the container environment (not the
  # command line), so it can't be read from `ps`. The env file
  # (radiance_api_key) defines VLLM_API_KEY; radiance reads it from there.
  "--api-key-env"
  "VLLM_API_KEY"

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

  "--override-chat-template"
  "/models/default.jinja"
  # Default chat template
  # "--chat-template"
  # "/models/default.jinja"
]
