{ ... }:
{
  programs.openclaw = {
    enable = true;

    # Nix-managed workspace bootstrap files (replace anything OpenClaw would
    # seed from templates; activation copies them into the workspace).
    workspace.bootstrapFiles = {
      agents = ./workspace/AGENTS.md;
      soul = ./workspace/SOUL.md;
      tools = ./workspace/TOOLS.md;
      identity = ./workspace/IDENTITY.md;
      user = ./workspace/USER.md;
    };

    # Read at gateway startup; file values are not inlined into the store.
    environment = {
      # Gateway auth token (ragenix: secrets/openclaw_gateway_token.age).
      OPENCLAW_GATEWAY_TOKEN = "/run/agenix/openclaw_gateway_token";
      # Radiance local-vLLM key (existing ragenix secret).
      RADIANCE_API_KEY = "/run/agenix/radiance_api_key";
    };

    config = {
      gateway = {
        mode = "local";
        # LAN exposure with token auth + explicit browser-origin allowlist.
        # Anyone on the LAN who knows the gateway token can use the webapp.
        bind = "lan";
        auth = {
          mode = "token";
          # Token comes from the ragenix secret via the env export above —
          # never plaintext (this repo is public).
          token = {
            source = "env";
            provider = "default";
            id = "OPENCLAW_GATEWAY_TOKEN";
          };
        };
        controlUi = {
          enabled = true;
          allowedOrigins = [
            "http://localhost:18789"
            "http://127.0.0.1:18789"
            "http://king:18789"
            "http://192.168.5.30:18789"
          ];
        };
      };

      models = {
        providers = {
          radiance = {
            baseUrl = "http://127.0.0.1:8000/v1";
            api = "openai-completions";
            apiKey = {
              source = "env";
              provider = "default";
              id = "RADIANCE_API_KEY";
            };
            models = [
              {
                id = "inkling";
                name = "inkling";
                contextWindow = 262144;
              }
              {
                id = "qwen";
                name = "qwen";
                contextWindow = 200000;
              }
            ];
          };
        };
      };

      agents = {
        defaults = {
          model = "radiance/inkling";
        };
      };
    };
  };
}
