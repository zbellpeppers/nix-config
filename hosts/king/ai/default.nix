{
  config,
  pkgs,
  ...
}:
let
  # radiance command lists live in ./docker_commands/ — one file per model.
  # ornith.nix is the radiance-ornith-1.5-35b-a3b-w4a8 set.
  ornithCmd = import ./docker_commands/ornith.nix;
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

      containerName = "radiance-ornith-1.5-35b-a3b-w4a8";

      # AMD GPU (ROCm): device nodes. The user/group a single-card model runs
      # under is controlled by the RADIANCE_UID/GID/RENDER_GID/VIDEO_GID env
      # vars; --group-add pins the host GPU device groups (100 = video, 303 =
      # render on this system).
      devices = [
        "/dev/kfd:/dev/kfd"
        "/dev/dri:/dev/dri"
      ];
      extraOptions = [
        "--group-add"
        "100"
        "--group-add"
        "303"
        "--security-opt"
        "seccomp=unconfined"
        "--ipc"
        "host"
      ];

      # Bind the host port (PORT) to the container. 0.0.0.0 as in the
      # compose file; every non-health request requires the bearer key.
      ports = [ "8000:8000" ];

      # The .rad containers, mounted read-only at /models.
      volumes = [
        "/home/zachary/projects/rad-models:/models:ro"
      ];

      # API key (radiance reads it from the env var named by --api-key-env).
      # Passed via --env-file so the secret is read at runtime, not baked into
      # the Nix build / repo.
      environmentFiles = [
        config.age.secrets.radiance_api_key.path
      ];

      environment = {
        RADIANCE_UID = "1000";
        RADIANCE_GID = "100";
        RENDER_GID = "303";
        VIDEO_GID = "26";
        RADIANCE_GPU = "0";
        # Uncomment and point at the host seccomp profile to confine:
        # RADIANCE_SECCOMP = "/srv/radiance/deploy/compose/seccomp-radiance.json";
      };

      # radiance commands (ornith-1.5-35b-a3b-w4a8) live in
      # ./docker_commands/ornith.nix.
      cmd = ornithCmd;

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
