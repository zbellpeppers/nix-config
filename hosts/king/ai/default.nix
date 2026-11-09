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

    # AI MCP Servers
    mcp-nixos
    mcp-searxng
    github-mcp-server
    nodejs_26
    uv
    mcp-server-fetch
    mcp-server-filesystem
    playwright-mcp

    # Harness
    lmstudio-bionic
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
        healthCheckTimeout = 60;
        sendLoadingState = true;
        models = {
          "Qwen" = {
            cmd = "${pkgs.llama-cpp-vulkan}/bin/llama-server --port \${PORT} --model /var/lib/llama-models/Qwen3.8-27B-UD-Q4_K_XL.gguf --model-draft /var/lib/llama-models/mtp-Qwen3.8-27B-Q4_0.gguf --spec-type draft-mtp --spec-draft-n-max 1 --ctx-size 131072 --cache-type-k q8_0 --cache-type-v q8_0 --cache-ram 16384 --metrics --jinja";
            name = "Qwen";
            ttl = 300;
          };
          "Ornith" = {
            cmd = "${pkgs.llama-cpp-vulkan}/bin/llama-server --port \${PORT} --model /var/lib/llama-models/Ornith-1.5-35B-A3B-APEX-MTP-Quality.gguf --ctx-size 131072 --cache-type-k q8_0 --cache-type-v q8_0 --spec-type draft-mtp --spec-draft-n-max 3 --cache-ram 16384 --metrics --jinja";
            name = "Ornith";
            ttl = 300;
          };
          "Flint" = {
            cmd = "${pkgs.llama-cpp-vulkan}/bin/llama-server --port \${PORT} --model /var/lib/llama-models/flint-nvfp4.gguf --ctx-size 131072 --cache-type-k q8_0 --cache-type-v q8_0 --cache-ram 16384 --metrics --jinja";
            name = "Flint";
            ttl = 300;
          };
          "Gemma" = {
            cmd = "${pkgs.llama-cpp-vulkan}/bin/llama-server --port \${PORT} --model /var/lib/llama-models/gemma-4-31B-it-qat-UD-Q4_K_XL.gguf --model-draft /var/lib/llama-models/mtp-gemma-4-31B-it-F16.gguf --spec-type draft-mtp --spec-draft-n-max 4 --ctx-size 131072 --cache-type-k q8_0 --cache-type-v q8_0 --cache-ram 16384 --metrics --jinja";
            name = "Gemma";
            ttl = 300;
          };
        };
      };
    };
  };
  systemd.services.llama-swap = {
    serviceConfig = {
      DynamicUser = lib.mkForce false;
      User = "zachary"; # or a dedicated llama-swap system user
      SupplementaryGroups = [
        "video"
        "render"
      ];
    };
  };
}
