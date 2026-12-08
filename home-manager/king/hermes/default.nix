# hermes-agent (NousResearch) — personal agent running alongside pi.
# HM module from the hermes-agent flake input: user services, no root.
# Model: local radiance (OpenAI-compatible; loopback needs no auth).
# Long-term memory: ai-memory over HTTP MCP — the bearer is rendered at
# connect time from the process environment (${AI_MEMORY_TOKEN}, loaded from
# the agenix env file), so the token never enters the nix store.
# Attribution caveat: the token is currently pi's user-scoped aim_ key, so
# hermes writes land as pi; a dedicated aim_hermes key is a follow-up.
{ inputs, pkgs, ... }:
{
  imports = [ inputs.hermes-agent.homeManagerModules.default ];

  # CLI on PATH (+ HERMES_HOME for the interactive session).
  programs.hermes-agent = {
    enable = true;
    # Electron desktop app + launcher; without a sessionTokenFile it runs
    # its own backend against the shared HERMES_HOME.
    desktop.enable = true;
  };

  services.hermes-agent = {
    enable = true;
    # The flake never passes `version` to the package (it defaults to
    # "0.0.0"), so pin the release version explicitly.
    package = inputs.hermes-agent.packages.${pkgs.system}.default.override {
      version = "1.0.0";
    };
    gateway.enable = true; # session hub; unit: hermes-agent
    backend.mode = "dashboard"; # + hermes-backend unit, admin panel on :9119
    backend.port = 9119;

    # Tools for the gateway unit's curated PATH (it omits nix profiles).
    extraPackages = with pkgs; [
      ripgrep
      fd
      gnumake
    ];

    hermesHomeFiles."SOUL.md" = ./docs/SOUL.md;

    environmentFiles = [ "/run/agenix/hermes_env" ];

    settings = {
      model = {
        base_url = "http://127.0.0.1:8000/v1";
        default = "qwen";
      };
      # keep auxiliary/compression LLM calls on radiance too (the default
      # summary model would reach for OpenRouter, which has no key here).
      compression.summary_model = "qwen";
      webapp.enabled = false; # desktop app replaces the browser webapp
      updates.check = false; # declarative box: no self-update checks
      telemetry.shared_metrics = {
        enabled = false;
        send = false;
      };
      sessions = {
        auto_prune = true;
        retention_days = 90; # only ENDED sessions; open/pinned untouched
      };
      agent = {
        disabled_toolsets = [ "web" ]; # no cloud keys here; dead weight
      };
    };

    mcpServers.ai-memory = {
      url = "http://127.0.0.1:49374/mcp";
      # \${...} is hermes' connect-time env rendering, NOT Nix interpolation.
      headers.Authorization = "Bearer \${AI_MEMORY_TOKEN}";
    };
  };
}