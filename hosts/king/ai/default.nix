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

    # AI Servers
    lmstudio

    # Harness
    goose-cli
    goose-desktop
    openclaw
  ];

  services = {
    ollama = {
      enable = true;
      port = 11434;
      host = "0.0.0.0";
      package = pkgs.ollama-vulkan;
      environmentVariables = {
        OLLAMA_CONTEXT_LENGTH = "32768";
      };
    };
  };
}
