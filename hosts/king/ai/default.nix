{
  pkgs,
  modules,
  config,
  ...
}:
{
  imports = [
    ./agent_packages.nix
    ./agent-rebuild.nix
    ./ai-memory.nix
    ./radiance
  ];

  # Nix-Agent config
  programs.nix-agent = {
    enable = true;
    flake = /home/zachary/nix-config;
    privilegedAutomation.enable = true;
    privilegedAutomation.user = "zachary";
  };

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
    rtk # nixpkgs tracks upstream; no self-maintained module needed

    graphviz # network/ER/state diagrams (dot -> svg/png)
    textidote # grammar/style linting for essays and reports
    qpdf # merge/split/repair PDF submission bundles
  ];
}
