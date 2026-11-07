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
  ];

  services = {
    ollama = {
      enable = true;
      port = 11434;
      host = "0.0.0.0";
      package = pkgs.ollama-vulkan;
      environmentVariables = {
        OLLAMA_CONTEXT_LENGTH = "65536";
      };
    };

    open-webui = {
      enable = true;
      host = "0.0.0.0";
      port = 3000;
      openFirewall = true;
      environment = {
        ANONYMIZED_TELEMETRY = "False";
        DO_NOT_TRACK = "True";
        SCARF_NO_ANALYTICS = "True";
        OLLAMA_BASE_URL = "http://192.168.5.30";
        ENABLE_AUTOCOMPLETE_GENERATION = "False";
        ENABLE_WEB_SEARCH = "True";
        WEB_SEARCH_RESULT_COUNT = "5";
        WEB_SEARCH_ENGINE = "searxng";
        SEARXNG_QUERY_URL = "https://searxng.bpf.onl/search?q=<query>";
      };
    };
  };
}
