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
    # backend (backend.mode = "none") against the services' ~/.hermes.
    desktop.enable = true;
  };

  # Managed again: activation writes ~/.hermes/.managed and the desktop
  # launcher sets HERMES_MANAGED, so config writes (desktop settings panes,
  # `hermes config set`) are refused — declare everything here instead.
  # Full key reference: ./docs/settings-reference.md (generated from v1.0.8 source).
  services.hermes-agent = {
    enable = true;
    package = hermesPackage;
    # RADIANCE_API_KEY only (env file, never inline). Merged into ~/.hermes/.env.
    # Literal runtime path: `config.age` is NixOS-level, not visible in HM.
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
        model = "muse";
        context_length = 327680; # radiance max-model-len for muse
      };
    };
  };
}
