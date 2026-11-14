{
  config,
  pkgs,
  modules,
  ...
}:
let
  # radiance command lists live in ./docker_commands/ — one file per model.
  ornithCmd = import ./docker_commands/ornith.nix;
  qwenCmd = import ./docker_commands/qwen.nix;
  sageCmd = import ./docker_commands/sage.nix;
in
{
  imports = [
    modules.goose
    ./agent_packages.nix # Separate file for packages agents are missing
  ];
  # Necessary for game access permissions
  boot.kernel.sysctl = {
    "kernel.yama.ptrace_scope" = 0;
  };

  # Allow external connections to 8000 / radiance
  networking = {
    firewall = {
      allowedTCPPorts = [ 8000 ];
    };
  };

  # Declarative Docker containers — each entry becomes a systemd service
  # (unit "docker-<name>" by default) that runs `docker run` on the image.
  # Requires virtualisation.docker.enable (already set in ./docker).
  # --restart unless-stopped is handled by the generated systemd unit, which
  # restarts the container process (the module has no restart field).
  # virtualisation.oci-containers = {
  #   # The module defaults to podman; pin to the docker daemon.
  #   backend = "docker";

  #   containers.radiance = {
  #     # The published radiance image (or a locally-built radiance:latest).
  #     image = "stilldeadcode/radiance:latest";
  #     serviceName = "radiance";
  #     # AMD GPU (ROCm): device nodes. The user/group a single-card model runs
  #     # under is controlled by the RADIANCE_UID/GID/RENDER_GID/VIDEO_GID env
  #     # vars; --group-add pins the host GPU device groups (26 = video, 303 =
  #     # render on this system).
  #     devices = [
  #       "/dev/kfd:/dev/kfd"
  #       "/dev/dri:/dev/dri"
  #     ];
  #     # Host networking (compose `network_mode: host`). Replaces the published ports
  #     # mapping. With host mode Docker's `-p` is redundant and conflicts, so the container
  #     # binds every host interface directly, IPv4 *and* IPv6, no NAT between it and a
  #     # reverse proxy; 0.0.0.0 as in the compose file. Every non-health request still
  #     # requires the bearer key. Each --option below mirrors a common.yaml setting.
  #     extraOptions = [
  #       "--group-add"
  #       "26" # video
  #       "--group-add"
  #       "303" # render
  #       "--security-opt"
  #       "seccomp=unconfined"
  #       "--ipc"
  #       "host"

  #       "--network=host"

  #       # --- docker-compose common.yaml equivalents with NO native NixOS option ---
  #       #   init: true
  #       "--init"
  #       # PID-1 reaping + clean SIGTERM delivery; the radiance
  #       # server finishes its in-flight step on shutdown instead
  #       # of being killed mid-generation.
  #       #   ulimits: { memlock: -1 }
  #       "--ulimit"
  #       "memlock=-1" # ROCm/nccl + large model mmaps can hit RLIMIT_MEMLOCK.

  #       #   stop_grace_period: 60s  — let the server flush / release cards on SIGTERM before
  #       #   systemd force-kills (the module has no native grace-period field).
  #       "--stop-timeout"
  #       "30"
  #     ];

  #     volumes = [
  #       "/home/zachary/projects/radiance/models:/models:ro"
  #       "/home/zachary/projects/radiance/chat-templates:/chat-templates:ro"
  #     ];

  #     # API key passed to radiance - read at runtime
  #     environmentFiles = [
  #       config.age.secrets.radiance_api_key.path
  #     ];

  #     environment = {
  #       RADIANCE_UID = "1000";
  #       RADIANCE_GID = "100";
  #       RENDER_GID = "303";
  #       VIDEO_GID = "26";
  #       RADIANCE_GPU = "0";
  #       ROCR_VISIBLE_DEVICES = "0";
  #     };

  #     # model specific commands
  #     cmd = qwenCmd;
  #   };
  # };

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
    mcp-server-memory

    # AI Harness
    pi-coding-agent
  ];
}
