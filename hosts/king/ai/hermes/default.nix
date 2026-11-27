{ config, ... }: {
  services.hermes-agent = {
    enable = true;
    settings = {
      # Enable local hermes webapp
      webapp = {
        enabled = true;
        host = "127.0.0.1";
        port = 9120;
      };
      # Local vLLM fleet (ai/radiance): OpenAI-compatible endpoint.
      providers.radiance = {
        base_url = "http://127.0.0.1:8000/v1";
        key_env = "RADIANCE_API_KEY";
      };
      model = {
        provider = "radiance";
        default = "qwen";
      };
    };
    # Secret env for vLLM - Radiance
    environmentFiles = [ config.age.secrets.radiance_api_env.path ];

    # Adds hermes cli to system packages
    addToSystemPackages = true;
  };
}
