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
    desktop.enable = true;
  };

  # Full key reference: ./docs/settings-reference.md (generated from v1.0.8 source).
  services.hermes-agent = {
    enable = true;
    package = hermesPackage;
    environmentFiles = ["/run/agenix/radiance_api_env"];
    settings = {
      model = {
        default = "muse";
        provider = "radiance";
      };
      providers.radiance = {
        base_url = "http://127.0.0.1:8000/v1";
        api_mode = "chat_completions";
        key_env = "RADIANCE_API_KEY";
        model = "muse"; # Let hermes auto-detect context-length
      };
    };
  };
}
