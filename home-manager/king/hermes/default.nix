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
  };

  # Baseline only: CLI + declarative ~/.hermes. No gateway, provider,
  # secrets, MCP, or documents yet — added deliberately from here.
  services.hermes-agent = {
    enable = true;
    package = hermesPackage;
  };
}
