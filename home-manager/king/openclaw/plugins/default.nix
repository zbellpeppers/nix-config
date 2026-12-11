# programs.openclaw.config.plugins, split out of ../default.nix (Dec 2026).
# aiMemoryOpenclawPlugin (generated there) is passed in by the caller.
{ aiMemoryOpenclawPlugin, pkgs }:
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
    "web-readability"
    "advisor"
    "rtk-rewrite"
    "self-review"
    "auto-recall"
    "diffs"
    "diffs-language-pack"
  ];
  load.paths = [
    "${aiMemoryOpenclawPlugin}"
    # Vendored upstream plugin (rtk repo openclaw/ @ v1.3.0, matching
    # modules/rtk); the gateway needs rtk on its runtime PATH too
    # (../default.nix runtimePackages). The manifest declares
    # activation.onStartup — the 12.x activation planner no longer
    # startup-loads plugins that omit it (that is why the bare vendored
    # copy silently never loaded).
    "${./rtk-rewrite}"
    # Repo plugin ported from pi's self-review extension: watermark-gated
    # agent_end fires a forked reviewer run (read/ls/exec) that edits skills
    # + INDEX.md in this repo, never commits. Replaces the stock
    # skill-workshop reviewer, which could only write its ad-hoc store.
    "${./self-review}"
    # Repo plugin ported from pi's auto-recall extension (memory half):
    # per-turn memory_query answer synthesis prepended to substantive user
    # prompts. pi-specific tool-activation half omitted (Tool Search owns
    # deferred tools here).
    "${./auto-recall}"
    # Official catalog plugins packaged by the nix-openclaw overlay
    # (pkgs.openclawRuntimePlugins, locked to the flake input's release);
    # same wiring the module's runtimePlugins option does, spelled out
    # because raw load.paths above can't be mixed with that option.
    "${pkgs.openclawRuntimePlugins.diffs}"
    "${pkgs.openclawRuntimePlugins."diffs-language-pack"}"
  ];
  entries.ai-memory = {
    enabled = true;
    # Handoff injection (before_prompt_build) and agent_end capture need
    # conversation-read access for non-bundled plugins.
    hooks.allowConversationAccess = true;
  };
  # Forks finished turns via runtime.subagent.runForkedTurn; same
  # conversation-access requirement as ai-memory.
  entries.self-review = {
    enabled = true;
    hooks.allowConversationAccess = true;
  };
  # Per-turn mem0-style recall; reads the current prompt in
  # before_prompt_build, so it needs the conversation-access grant like
  # ai-memory's handoff injection.
  entries.auto-recall = {
    enabled = true;
    hooks.allowConversationAccess = true;
  };
  # Stock bundled plugins, enabled by id (no packaging needed).
  # memory-core (memory_search/memory_get, dreaming) stays OFF even though
  # the allowlist exempts it: ai-memory is the memory system (AGENTS.md).
  entries.memory-core.enabled = false;
  entries.browser.enabled = true;
  entries.deep-research.enabled = true;
  entries.document-extract.enabled = true;
  entries.llm-task.enabled = true;
  entries.web-readability.enabled = true;
  entries.advisor.enabled = true;
  # Rewrites exec tool calls to `rtk <subcommand>` equivalents (token
  # savings); defaults: enabled = true, verbose = false.
  entries.rtk-rewrite.enabled = true;
  # Read-only diff viewer + its syntax-highlighting language pack.
  entries.diffs.enabled = true;
  entries.diffs-language-pack.enabled = true;
}
