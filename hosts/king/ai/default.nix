{ pkgs, ... }: {
  # Necessary for game access permissions
  boot.kernel.sysctl = {
    "kernel.yama.ptrace_scope" = 0;
  };

  environment.systemPackages = with pkgs; [
    # AI CLI Tools
    whichllm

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
      };
    };
  };
}
