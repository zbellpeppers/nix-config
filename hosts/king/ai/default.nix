{
  pkgs,
  config,
  ...
}:
{
  imports = [
    ./agent_packages.nix
  ];
  # Necessary for game access permissions
  boot.kernel.sysctl = {
    "kernel.yama.ptrace_scope" = 0;
  };

  environment.systemPackages = with pkgs; [
    # AI CLI Tools
    whichllm
    huggingface-cli
    git-xet

    # Tools for running MCP Servers
    nodejs_26
    uv

    # AI MCP Servers
    mcp-nixos
    mcp-searxng
    github-mcp-server
    context7-mcp
    mcp-server-time
    fff-mcp
    mcp-server-git
    mcp-server-fetch
  ];
  # oci-container for the radiance vLLM engine:
  # https://codeberg.org/StillDeadcode/radiance
  # Runs the fleet server as a systemd-managed docker container (docker-radiance.service).
  # The API key enters via environmentFiles (the radiance_oci_env age secret), never on the CLI.
  # seccomp=unconfined because dockerd's default profile refuses io_uring and the NUMA calls the
  # ROCm runtime needs (see the compose file's seccomp-radiance.json).
  virtualisation.oci-containers.backend = "docker";
  virtualisation.oci-containers.containers.radiance = {
    image = "stilldeadcode/radiance:latest";
    user = "1000:100";
    cmd = [
      "--config"
      "/etc/radiance/rad_fleet.yaml"
    ];
    # Not secret; same as the compose file's ROCR_VISIBLE_DEVICES.
    environment = {
      ROCR_VISIBLE_DEVICES = "0";
    };
    devices = [
      "/dev/kfd:/dev/kfd"
      "/dev/dri:/dev/dri"
    ];
    environmentFiles = [ config.age.secrets.radiance_oci_env.path ];
    log-driver = "json-file";
    volumes = [
      "/var/lib/ai-models:/models:ro"
      "/home/zachary/nix-config/hosts/king/ai/radiance/rad_fleet.yaml:/etc/radiance/rad_fleet.yaml:ro"
      "/home/zachary/nix-config/hosts/king/ai/radiance/templates:/chat-templates:ro"
      "/var/cache/radiance:/var/cache/radiance"
    ];
    extraOptions = [
      # Server binds the host's own addresses, no NAT.
      "--network=host"
      # Reder and video groups
      "--group-add"
      "303"
      "--group-add"
      "26"
      # The image's rootfs may not grant memlock automatically; unlimited as in
      # the compose file's ulimits.
      "--ulimit"
      "memlock=-1"
      # See the parity notes above.
      "--security-opt"
      "seccomp=unconfined"
      # Compose's `init: true`.
      "--init"
      # Compose's stop_grace_period: 60s
      "--stop-timeout"
      "60"
      # Compose's logging options.
      "--log-opt"
      "max-size=100m"
      "--log-opt"
      "max-file=5"
      # Compose's healthcheck mirrors the default start_period (15m) and the
      # busybox wget check on the same port the fleet file names (8000).
      "--health-cmd"
      "busybox wget -q -O /dev/null http://127.0.0.1:8000/health"
      "--health-interval"
      "30s"
      "--health-timeout"
      "5s"
      "--health-retries"
      "3"
      "--health-start-period"
      "15m"
    ];
  };
}
