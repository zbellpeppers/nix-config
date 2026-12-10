{
  pkgs,
  modules,
  config,
  ...
}:
{
  imports = [
    ./agent_packages.nix
    ./ai-memory.nix
    ./nix-agent.nix
  ];
  # Necessary for game access permissions
  boot.kernel.sysctl = {
    "kernel.yama.ptrace_scope" = 0;
  };

  environment.systemPackages = with pkgs; [
    huggingface-cli
    git-xet

    nodejs_26
    uv

    mcp-nixos
    mcp-searxng
    github-mcp-server
    context7-mcp
    mcp-server-time
    fff-mcp
    mcp-server-git
    mcp-server-fetch
    (pkgs.callPackage modules.rtk { }) # self-maintained: tracks upstream (1.3.0) ahead of nixpkgs

    graphviz # network/ER/state diagrams (dot -> svg/png)
    textidote # grammar/style linting for essays and reports
    qpdf # merge/split/repair PDF submission bundles
  ];

  # radiance vLLM engine: https://codeberg.org/StillDeadcode/radiance
  virtualisation.oci-containers.backend = "docker";
  virtualisation.oci-containers.containers.radiance = {
    image = "stilldeadcode/radiance:latest";
    user = "1000:100";
    cmd = [
      "--config"
      "/etc/radiance/radiance.yaml"
    ];
    ports = [ "0.0.0.0:8000:8000" ];
    # Not secret (matches the compose file).
    environment = {
      ROCR_VISIBLE_DEVICES = "0";
    };
    devices = [
      "/dev/kfd:/dev/kfd"
      "/dev/dri:/dev/dri"
    ];
    pull = "always";
    environmentFiles = [ config.age.secrets.radiance_oci_env.path ];
    log-driver = "json-file";
    volumes = [
      "/var/lib/ai-models:/models:ro"
      "/home/zachary/nix-config/hosts/king/ai/radiance/radiance.yaml:/etc/radiance/radiance.yaml:ro"
      "/home/zachary/nix-config/hosts/king/ai/radiance/templates:/chat-templates:ro"
      "/var/cache/radiance:/var/cache/radiance"
      "/var/lib/radiance/tier:/var/lib/radiance/tier"
    ];
    # Parity with the compose file (init, ulimits, logging, healthcheck).
    extraOptions = [
      # host networking, no NAT
      "--network=host"
      # render (303) and video (26) groups
      "--group-add"
      "303"
      "--group-add"
      "26"
      # Image rootfs may not grant memlock; unlimited, as in compose's ulimits
      "--ulimit"
      "memlock=-1"
      "--security-opt"
      "seccomp=unconfined"
      "--init"
      "--stop-timeout"
      "60"
      "--log-opt"
      "max-size=100m"
      "--log-opt"
      "max-file=5"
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

  # CPU embedding sidecar: Qwen3-Embedding-4B (Q8 GGUF) via llama.cpp's
  # OpenAI-compatible API on 0.0.0.0:9931, published as https://embed.bpf.onl
  services.llama-cpp = {
    enable = true;
    openFirewall = true;
    settings = {
      model = "/var/lib/ai-models/Qwen3-Embedding-4B-Q8_0.gguf";
      alias = "qwen3-embedding-4b";
      embeddings = true;
      host = "0.0.0.0";
      port = 9931;
      # llama.cpp divides ctx-size across --parallel slots; keep per-slot
      # 8192 (session pages run 4k+ tokens — the old 8192/4 = 2048 per slot
      # broke every embed). parallel 8 ≥ ai-memory's 5 concurrent document
      # embeds plus query headroom, so requests stop queueing and timing out.
      ctx-size = 65536;
      parallel = 8;
    };
  };
}
