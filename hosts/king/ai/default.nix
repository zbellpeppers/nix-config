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

    # Harness
    lmstudio-bionic
    goose-desktop
    goose-cli
  ];

  services = {
    # llama-cpp = {
    #   enable = true;
    #   openFirewall = true;
    #   package = pkgs.llama-cpp-vulkan;
    #   settings = {
    #     ctx-size = 131072;
    #     host = "0.0.0.0";
    #     alias = "Qwen";
    #     model = "/var/lib/llama-cpp/Qwen3.8-27B-UD-Q4_K_XL.gguf";
    #     model-draft = "/var/lib/llama-cpp/mtp-Qwen3.8-27B-Q4_0.gguf";
    #     spec-type = "draft-mtp";
    #     spec-draft-n-max = 3;
    #     port = 9931;
    #     sleep-idle-seconds = 300;

    #     # Additions suggested by Qwen3.8
    #     cache-type-k = "q8_0";
    #     cache-type-v = "q8_0";
    #     cache-ram = 16384;
    #     metrics = true;
    #   };
    # };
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
          "qwen-3-8" = {
            cmd = "${pkgs.llama-cpp-vulkan}/bin/llama-server --port \${PORT} --model /var/lib/llama-models/Qwen3.8-27B-UD-Q4_K_XL.gguf --model-draft /var/lib/llama-models/mtp-Qwen3.8-27B-Q4_0.gguf --spec-type draft-mtp --spec-draft-n-max 3 --ctx-size 131072 --cache-type-k q8_0 --cache-type-v q8_0 --cache-ram 16384 --metrics --jinja";
            name = "Qwen";
            ttl = 300;
          };
          "gemma-4" = {
            cmd = "${pkgs.llama-cpp-vulkan}/bin/llama-server --port \${PORT} --model /var/lib/llama-models/gemma-4-31B-it-UD-Q4_K_XL.gguf --model-draft /var/lib/llama-models/mtp-gemma-4-31B-it-BF16.gguf --spec-type draft-mtp --spec-draft-n-max 3 --ctx-size 131072 --cache-type-k q8_0 --cache-type-v q8_0 --cache-ram 16384 --metrics --jinja";
            name = "Gemma";
            ttl = 300;
          };
          "ornith-1-5" = {
            cmd = "${pkgs.llama-cpp-vulkan}/bin/llama-server --port \${PORT} --model /var/lib/llama-models/Ornith-1.5-35B-Q4_K_M.gguf --ctx-size 131072 --cache-type-k q8_0 --cache-type-v q8_0 --cache-ram 16384 --metrics --jinja";
            name = "Ornith";
            ttl = 300;
          };
        };
      };
    };
  };
  # # Required so that llama-cpp has the proper permissions
  # systemd.services.llama-cpp.serviceConfig.Environment = [
  #   "HOME=/var/lib/llama-cpp"
  #   "XDG_CACHE_HOME=/var/cache/llama-cpp"
  # ];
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
