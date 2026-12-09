# programs.openclaw.config.plugins, split out of ../default.nix (Dec 2026).
# aiMemoryOpenclawPlugin (generated there) is passed in by the caller.
{ aiMemoryOpenclawPlugin }:
{
  # Non-empty allowlist restricts loading to these ids (memory-core is
  # exempt as the selected memory plugin). Anything not listed stays
  # unloaded even if its entry below is enabled.
  allow = [
    "ai-memory"
    "browser"
    "deep-research"
    "document-extract"
    "llm-task"
    "skill-workshop"
    "web-readability"
    "advisor"
    "rtk-rewrite"
  ];
  load.paths = [
    "${aiMemoryOpenclawPlugin}"
    # Vendored upstream plugin (rtk repo openclaw/ @ v1.3.0, matching
    # modules/rtk); the gateway needs rtk on its runtime PATH too
    # (../default.nix runtimePackages).
    "${./rtk-rewrite}"
  ];
  entries.ai-memory = {
    enabled = true;
    # Handoff injection (before_prompt_build) and agent_end capture need
    # conversation-read access for non-bundled plugins.
    hooks.allowConversationAccess = true;
  };
  # Stock bundled plugins, enabled by id (no packaging needed).
  entries.browser.enabled = true;
  entries.deep-research.enabled = true;
  entries.document-extract.enabled = true;
  entries.llm-task.enabled = true;
  entries.skill-workshop = {
    enabled = true;
    # Background learning saves drafts only; review with /learn drafts
    # and promote keepers into the declarative skills config.
    config.autonomous.mode = "propose";
  };
  entries.web-readability.enabled = true;
  entries.advisor.enabled = true;
  # Rewrites exec tool calls to `rtk <subcommand>` equivalents (token
  # savings); defaults: enabled = true, verbose = false.
  entries.rtk-rewrite.enabled = true;
}
