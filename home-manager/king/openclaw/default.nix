{
  inputs,
  ...
}:
{
  imports = [ inputs.nix-openclaw.homeManagerModules.openclaw ];

  programs.openclaw = {
    enable = true;

    # The gateway wrapper reads these at runtime: values that look like file
    # paths are read unless the variable name ends in _FILE.
    environment = {
      RADIANCE_API_KEY = "/run/agenix/radiance_api_key";
      OPENCLAW_GATEWAY_TOKEN = "***";
    };

    workspace.bootstrapFiles = {
      agents = ./workspace/AGENTS.md;
      soul = ../pi/soul.md; # reuse pi's persona verbatim
      tools = ./workspace/TOOLS.md;
      identity = ./workspace/IDENTITY.md;
      user = ./workspace/USER.md;
    };

    config = {
      gateway = {
        mode = "local"; # loopback control plane; no channels enabled
        auth = {
          mode = "token";
          token = {
            source = "env";
            provider = "default";
            id = "OPENCLAW_GATEWAY_TOKEN";
          };
        };
      };

      agents.defaults.model.primary = "radiance/qwen";

      models.providers.radiance = {
        baseUrl = "http://127.0.0.1:8000/v1";
        api = "openai-completions";
        apiKey = {
          source = "env";
          provider = "default";
          id = "RADIANCE_API_KEY";
        };
        models = [
          {
            id = "qwen";
            name = "qwen";
            contextWindow = 327680; # matches radiance max-model-len
            maxTokens = 32768; # per-turn output cap; raise if turns truncate
            input = [ "text" ]; # text-only fleet entry (mm-max-patches: 0)
          }
        ];
      };
    };
  };
}
