# services.hermes-agent.settings — everything except the plugins.* subtree
# (plugins/default.nix: allow-list; plugins/<name>.nix: derivations + grants).
#
# The hermes-agent module deep-merges these definitions into config.yaml at
# activation (lib.recursiveUpdate): attrsets merge, but lists REPLACE — every
# list-valued key must be declared in exactly one file. Nix keys win over the
# live file; runtime keys nix never declares are preserved. Full key schema:
# docs/hermes-yaml-reference.yml (skill hermes-config).
{...}: {
  services.hermes-agent.settings = {
    model = {
      base_url = "http://127.0.0.1:8000/v1";
      default = "qwen";
      key_env = "RADIANCE_API_KEY";
    };
    # Keep auxiliary/compression LLM calls on radiance too. (summary_model was
    # a dead key — not in the schema; the summarizer knob is auxiliary.compression.*.)
    # Timeouts raised for the local reasoning model; prepare_ahead pre-writes the
    # summary near the trigger so compaction doesn't stall the turn. No
    # proactive_prune_tokens: it rewrites sent history and breaks radiance's
    # prefix cache (user decision, Dec 2026).
    compression = {
      threshold = 0.85;
      prepare_ahead = true;
    };
    auxiliary.compression = {
      model = "qwen";
      timeout = 300;
      no_progress_timeout = 120;
    };
    webapp.enabled = false; # desktop app replaces the browser webapp
    updates.check = false; # declarative box: no self-update checks
    # Declarative box: nothing installs or fetches at runtime outside the store.
    model_catalog.enabled = false; # picker lists from the in-repo snapshot
    security.allow_lazy_installs = false;
    lsp.install_strategy = "manual";
    telemetry.shared_metrics = {
      enabled = false;
      send = false;
    };
    sessions = {
      auto_prune = true;
      retention_days = 90; # only ENDED sessions; open/pinned untouched
    };
    # Global default effort (what the desktop composer reads; what
    # /reasoning --global writes). agent.reasoning_overrides is checked
    # before it (docs/hermes-yaml-reference.yml).
    agent.reasoning_effort = "xhigh";
    agent.reasoning_overrides = {
      qwen = "xhigh";
    };
    # Drop web (no cloud keys). platform_toolsets.cli replaces the CLI
    # default set, so "hermes-cli" is repeated; video is default-off and
    # pinned here.
    agent.disabled_toolsets = [
      "web"
      "image_gen"
      "tts"
    ];
    platform_toolsets.cli = [
      "hermes-cli"
      "video"
    ];
    # Defer heavy/episodic built-ins behind the tool_search bridge (first use
    # costs one tool_search round-trip). An explicit list REPLACES the
    # upstream default wholesale (docs/hermes-yaml-reference.yml
    # tools.tool_search.defer) — defaults kept verbatim, browser_exec +
    # skill_manage added.
    tools.tool_search.defer = [
      "computer_use"
      "session_search"
      "image_generate"
      "todo_list"
      "process_manage"
      "cronjob_manage"
      "browser_vault"
      "text_to_speech"
      "manage_connections"
      "browser_exec"
      "skill_manage"
      # Desktop GUI surface (desktop_ui, project and catalog toolsets)
      "drive_preview"
      "gui_tour"
      "desktop_preview"
      "annotate_preview"
      "manage_catalog"
      "show_tip"
      "desktop_project"
      "close_terminal"
      "set_theme"
      "read_terminal"
      "read_window_below"
      "focus_pane"
    ];
    display.skin = "dark-kanagawa";
    display.message_reactions = true;
    # "verbose": memory saves report WHAT changed (content previews) as
    # persistent transcript rows instead of the generic one-liner.
    display.memory_notifications = "verbose";
    # Replaced by the self-review plugin (plugins/self-review.nix), which
    # edits repo skills instead of ~/.hermes state. /refine still works.
    auxiliary.background_review.enabled = false;

    # Built-in memory stores off — long-term memory is ai-memory via MCP
    # (./ai-memory.nix).
    memory = {
      memory_enabled = false;
      user_profile_enabled = false;
    };
    # external_dirs pins the repo skills/ tree into the store READ-ONLY:
    # skill_manage creations still land in ~/.hermes/skills/, so declarative
    # skills cannot drift — edit the repo copy + rebuild. write_approval
    # gates every skill_manage mutation behind /skills pending -> diff ->
    # approve.
    skills = {
      external_dirs = ["${./skills}"];
      # Skill-index description chars in the prompt catalog (60..1024): the
      # 60-char default clipped most repo-skill descriptions mid-phrase and
      # under-routed; 120 restores routing signal at modest token cost.
      index_desc_limit = 120;
      write_approval = true;
    };

    # Model-routes ladder (advanced-delegation model_map backend): one local
    # model, so routes differ only in reasoning effort — cheap tiers keep
    # background subagents off the interactive session's GPU queue (radiance
    # caps at max-num-seqs=2). `default` serves tasks that pick no route.
    # Schema: plugin model_map.py ROUTE_FIELDS.
    delegation = {
      backend = "model_map";
      backends.model_map = {
        options = [
          {
            name = "fast";
            description = "Fully specified, verifiable work: renames, reformatting, bulk edits.";
            base_url = "http://127.0.0.1:8000/v1";
            model = "qwen";
            reasoning_effort = "low";
          }
          {
            name = "standard";
            description = "Specified feature slice or bug fix with tests.";
            base_url = "http://127.0.0.1:8000/v1";
            model = "qwen";
            reasoning_effort = "medium";
          }
          {
            name = "deep";
            description = "Cross-module work, hard debugging, final review.";
            base_url = "http://127.0.0.1:8000/v1";
            model = "qwen";
            reasoning_effort = "high";
          }
        ];
        default = "standard";
      };
    };
  };
}
