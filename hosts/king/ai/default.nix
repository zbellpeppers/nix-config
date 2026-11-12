{ pkgs, lib, ... }: {
  # Necessary for game access permissions
  boot.kernel.sysctl = {
    "kernel.yama.ptrace_scope" = 0;
  };

  # Separate package file for agents to add packages they're missing to
  imports = [ ./agent_packages.nix ];

  environment.systemPackages = with pkgs; [
    # AI CLI Tools
    whichllm
    huggingface-cli
    llama-cpp-vulkan
    git-xet

    # Tools for running MCP Servers
    nodejs_26
    uv

    # AI MCP Servers
    mcp-nixos
    mcp-searxng
    github-mcp-server
    context7-mcp
    playwright-mcp
    firecrawl-mcp
    codebase-memory-mcp
    mcp-server-time

    # Harness
    goose-desktop
    goose-cli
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
            cmd = "${pkgs.llama-cpp-vulkan}/bin/llama-server --port \${PORT} --model /var/lib/llama-models/Swift-1.5-Qwen3.8-27B-MXFP4-C-outQ4_K.gguf --spec-draft-model /var/lib/llama-models/Qwen3.8-27B-DFlash-bootstrap-Q8_0.gguf --spec-type draft-dflash --spec-draft-n-max 3 --spec-draft-n-min 0 --ctx-size 262144 --cache-type-k q4_0 --cache-type-v q4_0";
            name = "Qwen";
            ttl = 300;
          };
          "Qwopus" = {
            cmd = "${pkgs.llama-cpp-vulkan}/bin/llama-server --port \${PORT} --model /var/lib/llama-models/Qwopus3.8-27B-Coder-Flash-Q4_K_M.gguf --spec-draft-model /var/lib/llama-models/Qwen3.8-27B-DFlash2-Q4_K_M.gguf --spec-type draft-dflash --spec-draft-n-max 7 --ctx-size 262144 --cache-type-k q4_0 --cache-type-v q4_0";
            name = "Qwopus";
            ttl = 300;
          };
          "Ornith" = {
            cmd = "${pkgs.llama-cpp-vulkan}/bin/llama-server --port \${PORT} --model /var/lib/llama-models/Ornith-1.5-35B-A3B-MXFP4.gguf --spec-draft-model /var/lib/llama-models/Ornith-1.5-35B-A3B-DFlash2-draft-jzinno-F16.gguf --spec-type draft-dflash --spec-draft-n-max 4 --ctx-size 262144 --cache-type-k q4_0 --cache-type-v q4_0";
            name = "Ornith";
            ttl = 300;
          };
          "Flint" = {
            cmd = "${pkgs.llama-cpp-vulkan}/bin/llama-server --port \${PORT} --model /var/lib/llama-models/flint.MXFP4_MOE.gguf --spec-draft-model /var/lib/llama-models/Flint-DFlash2-BF16.gguf --spec-type draft-dflash --ctx-size 262144 --cache-type-k q4_0 --cache-type-v q4_0";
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
