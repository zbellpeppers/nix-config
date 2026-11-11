{ pkgs, lib, ... }: {
  # Necessary for game access permissions
  boot.kernel.sysctl = {
    "kernel.yama.ptrace_scope" = 0;
  };

  environment.systemPackages = with pkgs; [
    # AI CLI Tools
    whichllm
    huggingface-cli
    llama-cpp-vulkan
    git-xet

    # AI MCP Servers
    mcp-nixos
    mcp-searxng
    github-mcp-server
    nodejs_26
    uv
    context7-mcp
    playwright-mcp
    firecrawl-mcp

    # Harness
    goose-desktop
    goose-cli

    # Requested / missing Agent packages
    # Packages the agent needed but that were missing from the system.
    # Add here after confirming availability via mcp-nixos.
    python3Packages.pyyaml

    # Frequently-used agent tools (verified in nixpkgs 2026-11-11)
    yq # YAML/XML/TOML processing (jq-style)
    ripgrep # fast code/text search
    tree # directory listings
    zip
    unzip
    pandoc # document conversion (md, docx, pdf, ...)
    ffmpeg # audio/video processing
    imagemagick # image processing
    yt-dlp # media/web downloads
    delta # syntax-highlighted git pager
    tesseract # OCR
    tmux # terminal multiplexing / persistent sessions
    httpie # human-friendly HTTP client
    htop # process viewer
    ncdu # disk usage analysis
    entr # re-run commands on file change
  ];

  services = {
    llama-swap = {
      enable = true;
      listenAddress = "0.0.0.0";
      openFirewall = true;
      validateConfigFile = true;
      port = 9931;
      settings = {
        unloadTimeout = 30;
        globalConcurrencyLimit = 2;
        healthCheckTimeout = 60;
        sendLoadingState = true;
        models = {
          "Qwen" = {
            cmd = "${pkgs.llama-cpp-vulkan}/bin/llama-server --port \${PORT} --model /var/lib/llama-models/Swift-1.5-Qwen3.8-27B-MXFP4-C-outQ4_K.gguf --spec-type draft-mtp --spec-draft-n-max 1 --ctx-size 262144 --cache-type-k q8_0 --cache-type-v q8_0 --flash-attn on";
            name = "Qwen";
            ttl = 300;
          };
          "Ornith" = {
            cmd = "${pkgs.llama-cpp-vulkan}/bin/llama-server --port \${PORT} --model /var/lib/llama-models/Ornith-1.5-35B-A3B-MXFP4.gguf --spec-type draft-mtp --spec-draft-n-max 1 --ctx-size 262144 --cache-type-k q8_0 --cache-type-v q8_0 --flash-attn on";
            name = "Ornith";
            ttl = 300;
          };
          "Flint" = {
            cmd = "${pkgs.llama-cpp-vulkan}/bin/llama-server --port \${PORT} --model /var/lib/llama-models/flint.MXFP4_MOE.gguf --ctx-size 262144 --cache-type-k q8_0 --cache-type-v q8_0 --flash-attn on";
            name = "Flint";
            ttl = 300;
          };
        };
      };
    };
  };

  # Llama-swap needs a user to be able to read from /var/lib/llama-models
  systemd.services.llama-swap = {
    serviceConfig = {
      DynamicUser = lib.mkForce false;
      User = "zachary";
      SupplementaryGroups = [
        "video"
        "render"
      ];
    };
  };
}
