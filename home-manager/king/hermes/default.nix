{
  inputs,
  pkgs,
  ...
}: let
  system = pkgs.stdenv.hostPlatform.system;
  hermesPackage = inputs.hermes-agent.packages.${system}.default.override {version = "1.0.8";};
in {
  imports = [inputs.hermes-agent.homeManagerModules.default];

  programs.hermes-agent = {
    enable = true;
    package = hermesPackage;
    # Desktop app: launcher carries HERMES_HOME itself; runs its own
    # backend (backend.mode = "none"), so manual desktop configuration
    # writes ~/.hermes/config.yaml and survives rebuilds via deep-merge.
    desktop.enable = true;
  };

  # Baseline only: CLI + declarative ~/.hermes. No gateway, provider,
  # secrets, MCP, or documents yet — added deliberately from here.
  services.hermes-agent = {
    enable = true;
    package = hermesPackage;
  };
}
