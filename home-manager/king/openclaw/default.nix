# OpenClaw gateway: LAN-bound behind the openclaw.bpf.onl vhost, token auth
# via agenix, radiance (local vLLM) as the model provider — mirroring pi's
# provider/model config. MCP fleet lives in ./mcp.nix; skills in ./skills.nix.
{inputs, ...}: {
  imports = [inputs.nix-openclaw.homeManagerModules.openclaw ./mcp.nix ./skills.nix];

  # The upstream module renders the unit WITHOUT an [Install] section, so
  # home-manager never creates the default.target.wants symlink and the
  # gateway stays inactive (dead) after activation. Enablement lives in
  # Install.WantedBy (home-manager modules/systemd.nix).
  systemd.user.services.openclaw-gateway.Install.WantedBy = ["default.target"];

  programs.openclaw = {
    enable = true;

    # Values pointing at files are read at runtime (no _FILE suffix needed).
    environment.OPENCLAW_GATEWAY_TOKEN = "/run/agenix/openclaw_gateway_token";
    # radiance vLLM enforces the same bearer pi uses (!cat of this file).
    environment.RADIANCE_API_KEY = "/run/agenix/radiance_api_key";

    config.gateway = {
      mode = "local";
      # The OPNsense os-nginx vhost openclaw.bpf.onl proxies here from a
      # separate host (192.168.5.1) — loopback bind breaks that path.
      bind = "lan";
      publicOrigin = "https://openclaw.bpf.onl";
      trustedProxies = ["192.168.5.1"];
      auth = {
        mode = "token";
        token = {
          source = "env";
          provider = "default";
          id = "OPENCLAW_GATEWAY_TOKEN";
        };
      };
    };

    # radiance: local vLLM fleet, openai-completions adapter (the docs'
    # recommended api for /v1/chat/completions backends). The custom
    # loopback baseUrl is auto-trusted by the guarded fetch path — no
    # allowPrivateNetwork needed.
    config.models = {
      mode = "merge";
      providers.radiance = {
        api = "openai-completions";
        baseUrl = "http://127.0.0.1:8000/v1";
        name = "Radiance";
        apiKey = {
          source = "env";
          provider = "default";
          id = "RADIANCE_API_KEY";
        };
        models = [
          {
            id = "qwen";
            name = "Qwen (radiance)";
            input = ["text" "image"];
            reasoning = true;
            contextWindow = 327680; # radiance max-model-len (2 full sessions in the KV pool)
            maxTokens = 65536; # output cap, not window — mirrors pi
            # qwen4 template accepts only off/high/low/xhigh; medium maps to
            # the nearest supported level, minimal/max unsupported (mirrors pi).
            thinkingLevelMap = {
              off = "off";
              minimal = null;
              low = "low";
              medium = "high";
              high = "high";
              xhigh = "xhigh";
              max = null;
            };
          }
        ];
      };
    };

    config.agents.defaults = {
      model.primary = "radiance/qwen";
      thinkingDefault = "high"; # pi's modelThinkingLevels radiance/qwen = high
    };

    # Plugin allowlist: default-deny. Bundled plugins not listed here stay
    # off — including all 35 unused model providers. radiance needs no
    # provider plugin (openai-completions is a core adapter); memory-core
    # also force-enables via the implicit memory slot. To add a provider or
    # tool plugin later, put its id here explicitly.
    config.plugins.allow = [
      "acpx" # ACP runtime backend (sessions_spawn runtime: acp)
      "browser"
      "canvas"
      "deep-research"
      "device-pair"
      "document-extract" # attachment text extraction (message pipeline)
      "file-transfer"
      "github"
      "memory-core"
      "skill-workshop"
      "web-readability"
    ];

    # Workspace bootstrap files, sourced from the repo: SOUL.md/AGENTS.md
    # mirror pi's soul.md/SYSTEM.md; the rest blank. Setting this makes the
    # module set agents.defaults.skipBootstrap = true (Nix owns these).
    workspace.bootstrapFiles = {
      agents = ./docs/AGENTS.md;
      soul = ./docs/SOUL.md;
      tools = ./docs/TOOLS.md;
      identity = ./docs/IDENTITY.md;
      user = ./docs/USER.md;
    };
  };
}
