{
  pkgs,
  modules,
  config,
  ...
}: {
  imports = [
    ./agent_packages.nix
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
    (pkgs.callPackage modules.rtk {}) # self-maintained: tracks upstream (1.4.0) ahead of nixpkgs; pi extension vendored in king/pi/extensions/rtk/rtk.ts
    (pkgs.callPackage modules.goose-cli {}) # self-maintained: tracks upstream (v1.64.0) ahead of nixpkgs (1.60.2)
    (pkgs.callPackage modules.goose-desktop {}) # self-maintained: v1.64.0, bundles the sibling goose-cli above

    graphviz # network/ER/state diagrams (dot -> svg/png)
    textidote # grammar/style linting for essays and reports
    qpdf # merge/split/repair PDF submission bundles
  ];
}
