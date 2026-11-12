{
  config,
  pkgs,
  ...
}:
{
  # Necessary for game access permissions
  boot.kernel.sysctl = {
    "kernel.yama.ptrace_scope" = 0;
  };

  # Separate package file for agents to add packages they're missing to
  imports = [ ./agent_packages.nix ];

  # Declarative Docker containers — each entry becomes a systemd service
  # (unit "docker-<name>" by default) that runs `docker run` on the image.
  # Requires virtualisation.docker.enable (already set in ./docker).
  # --restart unless-stopped is handled by the generated systemd unit, which
  # restarts the container process (the module has no restart field).
  virtualisation.oci-containers = {
    # The module defaults to podman; pin to the docker daemon.
    backend = "docker";

    containers.vllm = {
      image = "ghcr.io/slybase/vllm-sly-radiance:1.11.0-rocm10.1";

      # AMD GPU (ROCm): device nodes; group-add has no dedicated option,
      # 44 = video, 109 = render on this system
      devices = [
        "/dev/kfd:/dev/kfd"
        "/dev/dri:/dev/dri"
      ];
      extraOptions = [
        "--group-add"
        "44"
        "--group-add"
        "109"
        "--security-opt"
        "seccomp=unconfined"
        "--ipc"
        "host"
      ];

      # Note: published ports bypass the NixOS firewall (0.0.0.0, as in the
      # original command). Bind to 127.0.0.1:8000:8000 to keep it local.
      ports = [ "8000:8000" ];

      volumes = [
        "/home/zachary/.cache/huggingface:/root/.cache/huggingface"
        # Named docker volumes replaced with host dirs (docker creates them
        # on first start):
        "/var/lib/vllm-cache:/root/.cache/vllm"
        "/var/lib/triton-cache:/root/.triton"
        "/var/lib/aiter-cache:/root/.aiter"
        # Chat template (bind-mount the host file into the container)
        "/home/zachary/Downloads/qwen-fixed-v22.5.jinja:/opt/qwen-fixed.jinja"
      ];

      # API key (vLLM reads VLLM_API_KEY from env). Passed via --env-file so the
      # secret is read at runtime, not baked into the Nix build / repo.
      environmentFiles = [
        config.age.secrets.vllm_api_key.path
      ];

      environment = {
        HIP_VISIBLE_DEVICES = "0";
        GPU_MAX_HW_QUEUES = "2";
        RADIANCE_MXFP4 = "1";
        RADIANCE_MXFP4_W4A8 = "1";
        RADIANCE_MXFP4_W4A8_MIN_M = "0";
        RADIANCE_MXFP4_DECODE_MAX_M = "128";
        RADIANCE_MXFP4_A_TILED_MIN_M = "513";
        RADIANCE_MXFP4_WPERM = "1";
        RADIANCE_LMHEAD_INT4 = "1";
        RADIANCE_FUSED_NORM_QUANT = "1";
        RADIANCE_KV_GROUP_SIZE = "8";
        RADIANCE_EMBED_INT8 = "1";
        RADIANCE_EMBED_BITS = "4";
        RADIANCE_MXFP4_WIDE_MAX_M = "192";
        RADIANCE_ADAPTIVE_WIDTH = "perseq";
      };

      # Everything after the image in the original docker run command
      cmd = [
        "--model"
        "bouroo/Qwopus3.8-27B-Coder-Flash-MXFP4-CT"
        "--served-model-name"
        "radiance"
        "--max-model-len"
        "262144"
        "--gpu-memory-utilization"
        "0.85"
        "--kv-cache-dtype"
        "fp8"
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
        "--max-num-seqs"
        "8"
        "--max-num-batched-tokens"
        "2048"
        "--compilation-config.cudagraph_mode"
        "FULL_DECODE_ONLY"
        "--compilation-config.cudagraph_capture_sizes"
        "[8,16,24,32,40,48,56,64]"
        "--enable-prefix-caching"
        "--no-async-scheduling"
        "--skip-mm-profiling"
        "--enable-mm-embeds"
        "--limit-mm-per-prompt.image"
        "0"
        "--limit-mm-per-prompt.video"
        "0"
        "--enable-auto-tool-choice"
        "--tool-call-parser"
        "qwen3_xml"
        "--reasoning-parser"
        "qwen3"
        "--chat-template"
        "/opt/qwen-fixed.jinja"
        "--default-chat-template-kwargs"
        "{\"reasoning_effort\": \"medium\"}"
        "--override-generation-config"
        "{\"temperature\": 1.0, \"top_p\": 0.95, \"top_k\": 20, \"min_p\": 0.0, \"presence_penalty\": 0.0}"
      ];

      # Pull once at runtime; auto-start at boot (both are the defaults,
      # stated for clarity)
      pull = "missing";
      autoStart = true;
    };
  };

  environment.systemPackages = with pkgs; [
    # AI CLI Tools
    whichllm
    huggingface-cli
    llama-cpp-rocm
    git-xet

    # Tools for running MCP Servers
    nodejs_26
    uv

    # AI MCP Servers
    mcp-nixos
    mcp-searxng
    github-mcp-server
    context7-mcp
    playwright-mcp
    firecrawl-mcp
    codebase-memory-mcp
    mcp-server-time
  ];

  # vLLM healthcheck: pings /health every 60s (first ping 60s after boot).
  # The NixOS oci-containers module has no native docker healthcheck, so this
  # is a systemd timer + service. It distinguishes:
  #   - container process dead  -> restart immediately
  #   - container alive, /health OK -> reset failure counter
  #   - container alive, /health failing -> count consecutive failures; only
  #     restart after a sustained window (THRESHOLD pings). This grace window
  #     matters: the server takes ~3-4 min to load, so a naive restart-on-fail
  #     would thrash during boot.
  systemd.services.vllm-healthcheck = {
    script = ''
      #!/usr/bin/env bash
      set -uo pipefail

      UNIT="docker-vllm"
      HEALTH_URL="http://127.0.0.1:8000/health"
      STATE_DIR="/var/lib/vllm-healthcheck"
      STATE_FILE="$STATE_DIR/fail_count"
      THRESHOLD=8   # ~8 minutes of sustained failure before restarting

      mkdir -p "$STATE_DIR"

      # Container process dead (crashed or stopped) -> restart it.
      if ! systemctl is-active --quiet "$UNIT"; then
        echo "[$UNIT] container not active; restarting"
        systemctl restart "$UNIT"
        exit 0
      fi

      # Container alive; check the API health endpoint.
      if curl -fsS --max-time 10 "$HEALTH_URL" >/dev/null 2>&1; then
        echo 0 > "$STATE_FILE"
        exit 0
      fi

      # Unhealthy: increment the consecutive-failure counter.
      count=$(cat "$STATE_FILE" 2>/dev/null || echo 0)
      count=$(( count + 1 ))
      echo "$count" > "$STATE_FILE"
      echo "[$UNIT] health check failed (consecutive: $count)"

      if [ "$count" -ge "$THRESHOLD" ]; then
        echo "[$UNIT] sustained failure; restarting container"
        echo 0 > "$STATE_FILE"
        systemctl restart "$UNIT"
      fi
      exit 0
    '';
    serviceConfig.Type = "oneshot";
  };

  systemd.timers.vllm-healthcheck = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBoot = "60s";
      OnUnitActive = "60s";
    };
  };
}
