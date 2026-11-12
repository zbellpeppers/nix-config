# Named vLLM `cmd` lists — one per model.
#
# Select the active set in default.nix:
#   cmd = (import ./vllm_cmds.nix).qwopus;
#
# Each entry is a flat list of strings (flag + value), exactly as the
# oci-containers module passes it to `docker run`.
#
# Flags shared by all models live in `common` so adding a new model is just
# `--model <repo>` plus any model-specific overrides. A model that needs to
# diverge from `common` can simply not use `++ common` and list its own.

let
  common = [
    "--served-model-name"
    "radiance"
    "--max-model-len"
    "262144"
    "--gpu-memory-utilization"
    "0.85"
    "--kv-cache-dtype"
    "fp8"
    "--max-num-seqs"
    "8"
    "--max-num-batched-tokens"
    "4096"
    "--no-async-scheduling"
    "--enable-auto-tool-choice"
    "--reasoning-parser"
    "qwen3"
  ];

in
{
  # --- Models ---
  # slybase/Swift-1.5-Qwen3.8-27B-heretic-MXFP4-GPTQ
  swift-heretic = [
    "--model"
    "slybase/Swift-1.5-Qwen3.8-27B-heretic-MXFP4-GPTQ"
    "--mamba-ssm-cache-dtype"
    "bfloat16"
    "--speculative-config.method"
    "dflash"
    "--speculative-config.model"
    "syvai/Qwen3.8-27B-DFlash2-W4A16"
    "--speculative-config.num_speculative_tokens"
    "7"
    "--speculative-config.draft_sample_method"
    "greedy"
    "--speculative-config.attention_backend"
    "TRITON_ATTN"
    "--attention-backend"
    "R4D_HYBRID"
    "--compilation-config.cudagraph_mode"
    "FULL_DECODE_ONLY"
    "--compilation-config.cudagraph_capture_sizes"
    "[8,16,24,32,40,48,56,64]"
    "--enable-prefix-caching"
    "--skip-mm-profiling"
    "--enable-mm-embeds"
    "--limit-mm-per-prompt.image"
    "0"
    "--limit-mm-per-prompt.video"
    "0"
    "--tool-call-parser"
    "qwen3_xml"
    "--chat-template"
    "/opt/qwen-fixed.jinja"
    "--default-chat-template-kwargs"
    "{\"reasoning_effort\": \"medium\"}"
    "--override-generation-config"
    "{\"temperature\": 1.0, \"top_p\": 0.95, \"top_k\": 20, \"min_p\": 0.0, \"presence_penalty\": 0.0}"
  ]
  ++ common;

  # bouroo/Qwopus3.8-27B-Coder-Flash-MXFP4-CT
  qwopus = [
    "--model"
    "bouroo/Qwopus3.8-27B-Coder-Flash-MXFP4-CT"
    "--attention-backend"
    "R4D"
    "–-speculative_config.method"
    "mtp"
    "–-speculative_config.num_speculative_tokens"
    "4"
    "--speculative_config.disabled_padded_drafter_batch"
    "true"
    "--tool-call-parser"
    "qwen3_coder"
    "--override-generation-config"
    "{\"temperature\": 0.7, \"top_p\": 0.95, \"top_k\": 20}"
  ]
  ++ common;
}
