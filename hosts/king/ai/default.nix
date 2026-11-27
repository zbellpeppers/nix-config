{
  pkgs,
  ...
}:
{
  imports = [
    # ./agent_packages.nix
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

    # AI Harness
    pi-coding-agent
    nur.repos.mattrobenolt.qmd # Needed for pi-memory
  ];
}
