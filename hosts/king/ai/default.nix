{ pkgs, ... }: {
  # Necessary for game access permissions
  boot.kernel.sysctl = {
    "kernel.yama.ptrace_scope" = 0;
  };

  environment.systemPackages = with pkgs; [
    whichllm
    lmstudio
    goose-cli
    goose-desktop
  ];

  # services = {
  #   ollama = {
  #     enable = true;
  #     port = 11434;
  #     host = "0.0.0.0";
  #     package = pkgs.ollama-rocm;
  #     modelsDir = "/home/zachary/projects/ollama-models";
  #     rocmOverrideGfx = "10.3.0";
  #     environmentVariables = {
  #       OLLAMA_CONTEXT_LENGTH = "32768";
  #     };
  #   };
  # };
}
