{ pkgs, ... }: {
  # Necessary for game access permissions
  boot.kernel.sysctl = {
    "kernel.yama.ptrace_scope" = 0;
  };

  environment.systemPackages = with pkgs; [
    # AI Powered terminals
    warp-terminal

    # AI CLI Tools
    whichllm
    huggingface-cli

    # AI MCP Servers
    mcp-nixos
    mcp-searxng
    github-mcp-server

    # Harness
    lmstudio-bionic
    goose-desktop
  ];

  services = {
    llama-cpp = {
      enable = true;
      openFirewall = true;
      package = pkgs.llama-cpp-vulkan;
      settings = {
        ctx-size = 131072;
        host = "0.0.0.0";
        model = "/var/lib/llama-cpp/Qwen3.8-27B-UD-Q4_K_XL.gguf";
        model-draft = "/var/lib/llama-cpp/mtp-Qwen3.8-27B-Q4_0.gguf";
        spec-type = "draft-mtp";
        spec-draft-n-max = 3;
        port = 9931;
        sleep-idle-seconds = 300;

        # Additions suggested by Qwen3.8
        cache-type-k = "q8_0";
        cache-type-v = "q8_0";
        cache-ram = 16384;
        metrics = true;
      };
    };
  };
  # Required so that llama-cpp has the proper permissions
  systemd.services.llama-cpp.serviceConfig.Environment = [
    "HOME=/var/lib/llama-cpp"
    "XDG_CACHE_HOME=/var/cache/llama-cpp"
  ];
}
