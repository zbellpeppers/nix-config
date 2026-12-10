# services.hermes-agent.settings — everything except the plugins.* subtree,
# which lives in plugins/default.nix (allow-list) + the per-plugin files
# (derivations, capability grants).
#
# settings is a deepConfigType option: the hermes-agent module deep-merges
# (lib.recursiveUpdate) the definitions from ALL modules into config.yaml at
# activation. Attrset slices therefore merge across files, but lists REPLACE
# — every list-valued key (agent.disabled_toolsets, platform_toolsets.cli,
# skills.external_dirs, …) must be declared in exactly one file.
#
# Full key schema: docs/hermes-yaml-reference.yml. Nix keys win over the live
# file; runtime keys nix never declares are preserved (skill hermes-config).
{ ... }:
{
  services.hermes-agent.settings = {
    model = {
      base_url = "http://127.0.0.1:8000/v1";
      default = "qwen";
      key_env = "RADIANCE_API_KEY";
    };
    # keep auxiliary/compression LLM calls on radiance too (the default
    # summary model would reach for OpenRouter, which has no key here).
    # threshold 0.8: compact at 80% of the window (default 0.50; also
    # overrides the 0.75 floor for sub-512K windows).
    compression = {
      summary_model = "qwen";
      threshold = 0.8;
    };
    webapp.enabled = false; # desktop app replaces the browser webapp
    updates.check = false; # declarative box: no self-update checks
    # Declarative box: nothing installs or fetches at runtime outside the store.
    model_catalog.enabled = false; # model picker lists from the in-repo snapshot
    security.allow_lazy_installs = false; # no PyPI lazy-installs of backend extras
    lsp.install_strategy = "manual"; # language servers from PATH only, never npm-installed
    telemetry.shared_metrics = {
      enabled = false;
      send = false;
    };
    sessions = {
      auto_prune = true;
      retention_days = 90; # only ENDED sessions; open/pinned untouched
    };
    # Per-model reasoning effort: qwen -> xhigh (docs/hermes-yaml-reference.yml,
    # agent.reasoning_overrides; checked before global agent.reasoning_effort).
    agent.reasoning_overrides = {
      qwen = "high";
    };
    # Toolsets: drop web (no cloud keys), image gen and TTS everywhere.
    # video (video_analyze) is default-off -> explicit cli pin (what
    # `hermes tools` writes) layers it on the hermes-cli composite.
    agent.disabled_toolsets = [
      "web"
      "image_gen"
      "tts"
    ];
    platform_toolsets.cli = [
      "hermes-cli"
      "video"
    ];
    display.skin = "dark-kanagawa";
    # Desktop tapbacks: enables the react_to_message tool (desktop_ui
    # toolset); off by default upstream.
    display.message_reactions = true;
    # Memory-save notices (/refine; the built-in background review is off,
    # see auxiliary below): report WHAT changed (content previews from the
    # tool calls) instead of the generic "Skill 'x' patched" line. The
    # desktop renders these as persistent transcript rows (review.summary),
    # not transients.
    display.memory_notifications = "verbose";
    # Built-in post-turn review OFF: the self-review plugin
    # (plugins/self-review.nix) replaces it with a pi-style signal-gated
    # fork that edits repo skills instead of ~/.hermes state. /refine still
    # works.
    auxiliary.background_review.enabled = false;

    # Built-in memory stores off — long-term memory is ai-memory via MCP
    # (./ai-memory.nix). Keys: docs/hermes-yaml-reference.yml (memory section).
    memory = {
      memory_enabled = false;
      user_profile_enabled = false;
    };
    # Repo-managed skills (skills/ tree: nix-config, nix-verify, ...): pinned
    # into the store via external_dirs, which hermes treats READ-ONLY —
    # skill_manage creation still lands in ~/.hermes/skills/, so declarative
    # skills cannot drift. Edit the repo copy + rebuild to change them.
    # write_approval gates every skill_manage mutation (foreground turns AND
    # the background review fork) behind /skills pending -> diff -> approve.
    skills = {
      external_dirs = [ "${./skills}" ];
      write_approval = true;
    };

    # Model-routes ladder (advanced-delegation model_map backend): one local
    # model, so routes differ only in reasoning effort — cheap tiers keep
    # background subagents off the interactive session's GPU queue (radiance
    # caps at max-num-seqs=2). Cheapest first; `default` serves tasks that
    # pick no route. Schema: plugin model_map.py ROUTE_FIELDS (name,
    # description, model + provider|base_url; no named provider here, so
    # each route targets radiance directly).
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
