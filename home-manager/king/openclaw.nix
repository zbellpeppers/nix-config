{
  config,
  pkgs,
  nixosConfig,
  ...
}:

{
  # Note: no `home.packages = [ pkgs.openclaw ]` here — the nix-openclaw
  # homeManagerModule already installs the CLI (batteries-included variant).
  # programs.git is enabled, so it wraps `openclaw` with the bundled toolchain
  # minus git; adding plain `pkgs.openclaw` (which bundles git too) produces a
  # second `openclaw-<version>` store path and breaks the home-manager buildEnv
  # with a conflicting-subpath error on `bin/openclaw`.
  programs.openclaw = {
    enable = true;

    # Nix-managed workspace bootstrap files (materialized into
    # ~/.openclaw/workspace on activation)
    workspace.bootstrapFiles = {
      agents = ./openclaw/workspace/AGENTS.md;
      soul = ./openclaw/workspace/SOUL.md;
      tools = ./openclaw/workspace/TOOLS.md;
      identity = ./openclaw/workspace/IDENTITY.md;
      user = ./openclaw/workspace/USER.md;
    };

    # Discord is an OpenClaw runtime plugin, packaged immutably by nix-openclaw
    # (pre-locked in the overlay — no hashes to manage)
    runtimePlugins = [ "discord" ];

    # goplaces is default-enabled by nix-openclaw; its bundled flake contains a
    # mutable path lock that this Nix version rejects, and we have no Google
    # Places keys anyway. Disable it.
    bundledPlugins = {
      goplaces.enable = false;
    };

    # Values that point to files are read into the environment at runtime,
    # so no plaintext secrets ever land in the Nix store or in git.
    environment = {
      OPENCLAW_GATEWAY_TOKEN = nixosConfig.age.secrets.openclaw_gateway_token.path;
      DISCORD_BOT_TOKEN = nixosConfig.age.secrets.openclaw_discord_bot_token.path;
      RADIANCE_API_KEY = nixosConfig.age.secrets.openclaw_radiance_api_key.path;
    };

    config = {
      gateway.mode = "local";

      # Local model: Radiance gateway (OpenAI-compatible), model id "radiance"
      # (Qwen 3.8 27B IQ5R, max-model-len 196608) on port 8000 (host network).
      agents.defaults.model.primary = "radiance/radiance";

      models = {
        mode = "merge";
        providers.radiance = {
          baseUrl = "http://127.0.0.1:8000/v1";
          apiKey = {
            source = "env";
            provider = "default";
            id = "RADIANCE_API_KEY";
          };
          api = "openai-completions";
          timeoutSeconds = 300;
          models = [
            {
              id = "radiance";
              name = "Radiance (Qwen 3.8 27B IQ5R)";
              reasoning = false;
              input = [ "text" ];
              cost = {
                input = 0;
                output = 0;
                cacheRead = 0;
                cacheWrite = 0;
              };
              contextWindow = 196608;
              maxTokens = 8192;
            }
          ];
        };
      };

      channels.discord = {
        enabled = true;
        token = {
          source = "env";
          provider = "default";
          id = "DISCORD_BOT_TOKEN";
        };
        intents.messageContent = true;

        # DMs: default policy is "pairing" — DM the bot first, it replies with
        # a pairing code, then approve once from the CLI:
        #   openclaw pairing approve discord <code>
        # After that, your account is permanently allowed.
        #
        # Guilds (optional, later): copy your Server ID (Developer Mode) and add:
        #   groupPolicy = "allowlist";
        #   guilds = {
        #     "<your-server-id>" = { requireMention = true; };
        #   };
      };
    };
  };
}
