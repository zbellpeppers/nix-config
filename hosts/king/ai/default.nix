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
    llama-swap = {
      enable = true;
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
            cmd = "${pkgs.llama-cpp-vulkan}/bin/llama-server --port \${PORT} --model /var/lib/ai-models/Swift-1.5-Qwen3.8-27B-MXFP4-C-outQ4_K.gguf --spec-draft-model /var/lib/llama-models/Qwen3.8-27B-DFlash-bootstrap-Q8_0.gguf --spec-type draft-dflash --spec-draft-n-max 3 --spec-draft-n-min 0 --ctx-size 262144 --cache-type-k q4_0 --cache-type-v q4_0 --jinja";
            name = "Qwen";
            ttl = 300;
          };
          "Qwopus" = {
            cmd = "${pkgs.llama-cpp-vulkan}/bin/llama-server --port \${PORT} --model /var/lib/ai-models/Jackrong_Qwopus3.8-27B-Coder-Flash-Q5_K_M.gguf --spec-type draft-mtp --spec-draft-n-max 3 --ctx-size 196608 --cache-type-k q8_0 --cache-type-v q8_0 --jinja --chat-template-file /var/lib/ai-chat-templates/default.jinja";
            name = "Qwopus";
            ttl = 300;
          };
          "Ornith" = {
            cmd = "${pkgs.llama-cpp-vulkan}/bin/llama-server --port \${PORT} --model /var/lib/ai-models/Ornith-1.5-35B-A3B-MXFP4.gguf --spec-draft-model /var/lib/llama-models/Ornith-1.5-35B-A3B-DFlash2-draft-jzinno-F16.gguf --spec-type draft-dflash --spec-draft-n-max 4 --ctx-size 262144 --cache-type-k q4_0 --cache-type-v q4_0 --jinja";
            name = "Ornith";
            ttl = 300;
          };
          "Flint" = {
            cmd = "${pkgs.llama-cpp-vulkan}/bin/llama-server --port \${PORT} --model /var/lib/ai-models/flint-Q4_0_ROCMFP4_Q8ATTN.gguf --ctx-size 262144 --cache-type-k q4_0 --cache-type-v q4_0 --flash-attn on --jinja --temp 1.0 --top-p 0.95 --top-k 20";
            name = "Flint";
            ttl = 300;
          };
        };
      };
    };
  };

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
    mcp-server-memory

    # AI Harness
    pi-coding-agent
  ];
}
