# The app config: everything under services.hermes-agent.settings, which
# hermes renders to $HERMES_HOME/config.yaml (activation merges these keys
# into the file on disk; hermes may write other keys at runtime).
#
# This is the file you will most often want to open: model choice, plugin
# toggles, memory behavior, the radiance endpoint.
{ lib, pkgs, inputs, ... }:
let
  pluginDefs = import ./plugins { inherit lib pkgs; };

  # ai-memory: git-backed long-term memory server (hosts/king/ai/ai-memory.nix),
  # reached over lifecycle hooks (capture + handoff injection below) and an MCP
  # server (mcp.nix). Hermes shlex.split's each hook command and runs it with no
  # shell, so each entry invokes the native `ai-memory hook` exec-form directly.
  # The server runs tokenless on loopback, so no token lives here; the client
  # data dir holds hook spool/state.
  aiMemoryBin = lib.getExe inputs.ai-memory.packages."x86_64-linux".default;
  aiMemoryDataDir = "/var/lib/ai-memory";
  aiMemoryHook = event: {
    command = "${aiMemoryBin} --data-dir ${aiMemoryDataDir} hook --event ${event} --agent hermes --server-url http://127.0.0.1:49374";
    timeout = 20;
  };
in
{
  services.hermes-agent.settings = {
    display = {
      skin = "dark-kanagawa";
      # "verbose": the review fork's prose is never published — its tool writes
      # surface as action lines, and verbose adds content previews so skill
      # writes can be reviewed and promoted into the repo before skills-wipe
      # removes them on the next switch.
      memory_notifications = "verbose";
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
      # Memory is ai-memory (external: lifecycle hooks + an MCP server), not a
      # hermes memory.provider — built-in flat-file memory stays off.
      memory_enabled = false;
      user_profile_enabled = false;
    };

    # ai-memory lifecycle hooks. The gateway has no terminal to approve hooks
    # on, so hooks_auto_accept registers the declared hooks without a prompt
    # (they would otherwise be skipped as "not allowlisted").
    hooks_auto_accept = true;
    hooks = {
      pre_tool_call = [ (aiMemoryHook "pre-tool-use") ];
      post_tool_call = [ (aiMemoryHook "post-tool-use") ];
      on_session_start = [ (aiMemoryHook "session-start") ];
      pre_llm_call = [ (aiMemoryHook "user-prompt-submit") ];
      on_session_end = [ (aiMemoryHook "stop") ];
      on_session_finalize = [ (aiMemoryHook "session-end") ];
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

    # Self-improvement review (background_review): re-enabled with ground rules.
    # The fork inherits the workspace AGENTS.md verbatim with the parent's system
    # prompt, so its "Self-improvement review" section (repo root) carries the
    # NixOS rules: declarative box, read-only store-symlink skills, skills-wipe
    # deletes undeclared skills, built-in memory off (ai-memory is the store).
    # Previously disabled because the reviewer assumed a traditional install.
    auxiliary = {
      background_review = {
        enabled = true;
      };
    };

    # Plugins (opt-in): bundled plugins by name, plus every plugin
    # declared under ./plugins/ (registered names come from each plugin's
    # definition, not the directory name).
    plugins = {
      enabled = [
        "disk-cleanup"
        "security-guidance"
      ]
      ++ lib.attrValues (lib.mapAttrs (_: pluginDef: pluginDef.name) pluginDefs);
    };
  };
}
