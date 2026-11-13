{
  config,
  pkgs,
  ...
}:
let
  # radiance command lists live in ./docker_commands/ — one file per model.
  # ornith.nix is the radiance-ornith-1.5-35b-a3b-w4a8 set.
  ornithCmd = import ./docker_commands/ornith.nix;
  qwenCmd = import ./docker_commands/qwen.nix;
in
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

    containers.radiance = {
      # The published radiance image (or a locally-built radiance:latest).
      image = "stilldeadcode/radiance:latest";

      # AMD GPU (ROCm): device nodes. The user/group a single-card model runs
      # under is controlled by the RADIANCE_UID/GID/RENDER_GID/VIDEO_GID env
      # vars; --group-add pins the host GPU device groups (26 = video, 303 =
      # render on this system).
      devices = [
        "/dev/kfd:/dev/kfd"
        "/dev/dri:/dev/dri"
      ];
      # Host networking (compose `network_mode: host`). Replaces the published ports
      # mapping. With host mode Docker's `-p` is redundant and conflicts, so the container
      # binds every host interface directly, IPv4 *and* IPv6, no NAT between it and a
      # reverse proxy; 0.0.0.0 as in the compose file. Every non-health request still
      # requires the bearer key. Each --option below mirrors a common.yaml setting.
      extraOptions = [
        "--group-add"
        "26" # video
        "--group-add"
        "303" # render
        "--security-opt"
        "seccomp=unconfined"
        "--ipc"
        "host"

        # Checks for the named variable as a env and replaces it
        "--api-key-env"
        "VLLM_API_KEY"

        # Override default chat template with mine
        "--override-chat-template"
        "/chat-templates/default.jinja"

        # Set discoverable model name
        "--served-model-name"
        "radiance"

        # Bind to all interfaces on the host-mapped port.
        "--host"
        "0.0.0.0"
        "--port"
        "8000"

        # --- docker-compose common.yaml equivalents with NO native NixOS option ---
        #   init: true
        "--init"
        # PID-1 reaping + clean SIGTERM delivery; the radiance
        # server finishes its in-flight step on shutdown instead
        # of being killed mid-generation.
        #   ulimits: { memlock: -1 }
        "--ulimit"
        "memlock=-1" # ROCm/nccl + large model mmaps can hit RLIMIT_MEMLOCK.

        #   network_mode: host  (see comment on this block above)
        "--network"
        "host"

        #   stop_grace_period: 60s  — let the server flush / release cards on SIGTERM before
        #   systemd force-kills (the module has no native grace-period field).
        "--stop-timeout"
        "30"
      ];

      volumes = [
        "/home/zachary/projects/rad-models:/models:ro"
        "/home/zachary/projects/ai-chat-templates:/chat-templates:ro"
      ];

      # API key passed to radiance - read at runtime
      environmentFiles = [
        config.age.secrets.radiance_api_key.path
      ];

      environment = {
        RADIANCE_UID = "1000";
        RADIANCE_GID = "100";
        RENDER_GID = "303";
        VIDEO_GID = "26";
        RADIANCE_GPU = "0";
      };

      # model specific commands
      cmd = qwenCmd;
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

      UNIT="docker-radiance"
      HEALTH_URL="http://127.0.0.1:8000/health"
      STATE_DIR="/var/lib/radiance-healthcheck"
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
