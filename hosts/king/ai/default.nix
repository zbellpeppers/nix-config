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

    # Harness
    lmstudio-bionic
  ];
}
