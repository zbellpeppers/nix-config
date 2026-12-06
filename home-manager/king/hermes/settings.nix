# The app config: everything under services.hermes-agent.settings, which
# hermes renders to $HERMES_HOME/config.yaml (activation merges these keys
# into the file on disk; hermes may write other keys at runtime).
#
# This is the file you will most often want to open: model choice, plugin
# toggles, memory behavior, the radiance endpoint.
{ lib, pkgs, ... }:
let
  pluginDefs = import ./plugins { inherit lib pkgs; };
in
{
  services.hermes-agent.settings = {
    display = {
      skin = "dark-kanagawa";
    };

    sessions = {
      auto_prune = true;
      retention_days = 90; # only ENDED sessions; open/pinned are never touched
    };

    # Enable Hermes webapp
    webapp = {
      enabled = true;
      host = "127.0.0.1";
      port = 9120;
    };

    updates.check = false;

    memory = {
      # Mnemosyne (local SQLite) is the memory provider.
      # provider = "mnemosyne";
      memory_enabled = false;
      user_profile_enabled = false;
    };

    # Local vLLM fleet (ai/radiance): OpenAI-compatible endpoint.
    providers.radiance = {
      base_url = "http://127.0.0.1:8000/v1";
      key_env = "RADIANCE_API_KEY";
    };

    agent = {
      reasoning_effort = "xhigh";
      # Globally strip the built-in web toolset (web_search + web_extract).
      disabled_toolsets = [ "web" ];
    };

    model = {
      provider = "radiance";
      default = "qwen";
    };

    # Disable metrics
    telemetry = {
      shared_metrics = {
        enabled = false;
        send = false;
      };
    };

    # Disable self-improvement review as it was disregarding nix-config
    auxiliary = {
      background_review = {
        enabled = false;
      };
    };

    # Plugins (opt-in): bundled plugins by name, plus every plugin
    # declared under ./plugins/ (registered names come from each plugin's
    # definition, not the directory name — lcm-x registers as
    # hermes-lcm-x).
    plugins = {
      enabled = [
        "disk-cleanup"
        "security-guidance"
      ]
      ++ lib.attrValues (lib.mapAttrs (_: pluginDef: pluginDef.name) pluginDefs);
    };

    # lcm-x context engine (replaces the built-in compressor; see the
    # hermes-config skill for the engine catalog).
    context = {
      engine = "lcm-x";
    };
  };
}
