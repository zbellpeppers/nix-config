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
      package = pkgs.llama-cpp-rocm;
      settings = {
        ctx-size = 262144;
        host = "0.0.0.0";
        model = "/var/lib/llama-cpp/Muse-Glimmer-30B-UD-Q6_K_XL.gguf";
        port = 9931;
      };
    };
  };
}
