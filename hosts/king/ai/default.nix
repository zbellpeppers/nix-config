{
  config,
  pkgs,
  modules,
  ...
}:
let
  # radiance command lists live in ./docker_commands/ — one file per model.
  ornithCmd = import ./docker_commands/ornith.nix;
  qwenCmd = import ./docker_commands/qwen.nix;
  sageCmd = import ./docker_commands/sage.nix;
in
{
  imports = [
    modules.goose
    ./agent_packages.nix # Separate file for packages agents are missing
  ];
  # Necessary for game access permissions
  boot.kernel.sysctl = {
    "kernel.yama.ptrace_scope" = 0;
  };

  # Allow external connections to 8000 / radiance
  networking = {
    firewall = {
      allowedTCPPorts = [ 8000 ];
    };
  };
  services = {
    llama-cpp = {
      enable = true;
      package = pkgs.llama-cpp-rocm;
      openFirewall = true;
      settings = {
        host = "0.0.0.0";
        port = 8080;
        model = "/var/lib/ai-models/Swift-1.5-Qwen3.8-27B-Q5_K_M.gguf";
        chat-template = "/var/lib/ai-chat-templates/default_latest.jinja";
        alias = "llama";
        ctx-size = 196608;
        reasoning-effort = "xhigh";
      };
    };

    llama-swap = {
      enable = false;
      listenAddress = "0.0.0.0";
      openFirewall = true;
      validateConfigFile = true;
      port = 8080;
      settings = {
        unloadTimeout = 30;
        globalConcurrencyLimit = 2;
        healthCheckTimeout = 60;
        sendLoadingState = true;
        models = {
          "Qwen" = {
            cmd = "${pkgs.llama-cpp-vulkan}/bin/llama-server --port \${PORT} --model /var/lib/ai-models/Swift-1.5-Qwen3.8-27B-Q5_K_M.gguf --ctx-size 196608 --cache-type-k q8_0 --cache-type-v q8_0";
            name = "Qwen";
            ttl = 600;
          };
          "Qwopus" = {
            cmd = "${pkgs.llama-cpp-vulkan}/bin/llama-server --port \${PORT} --model /var/lib/ai-models/Jackrong_Qwopus3.8-27B-Coder-Flash-Q5_K_M.gguf --spec-type draft-mtp --spec-draft-n-max 3 --ctx-size 196608 --cache-type-k q8_0 --cache-type-v q8_0 --jinja --chat-template-file /var/lib/ai-chat-templates/default.jinja";
            name = "Qwopus";
            ttl = 600;
          };
          "Tiel" = {
            cmd = "${pkgs.llama-cpp-vulkan}/bin/llama-server --port \${PORT} --model /var/lib/ai-models/Tiel-Coder-35B-A3B-MTP-UD-Q4_K_XL.gguf --spec-type draft-mtp --spec-draft-n-max 1 --ctx-size 196608 --cache-type-k q8_0 --cache-type-v q8_0";
            name = "Tiel";
            ttl = 600;
          };
          "Flint" = {
            cmd = "${pkgs.llama-cpp-vulkan}/bin/llama-server --port \${PORT} --model /var/lib/ai-models/Flint-APEX-Quality.gguf --ctx-size 196608 --cache-type-k q8_0 --cache-type-v q8_0";
            name = "Flint";
            ttl = 600;
          };
        };
      };
    };
  };

  environment.systemPackages = with pkgs; [
    # AI CLI Tools
    whichllm
    huggingface-cli
    llama-cpp-rocm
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
    mcp-server-memory

    # AI Harness
    pi-coding-agent
  ];
}
