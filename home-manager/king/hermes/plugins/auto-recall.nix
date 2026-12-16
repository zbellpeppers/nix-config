# auto-recall: mem0-style per-turn recall — the memory + skill halves of
# pi's auto-recall extension ported to a hermes pre_llm_call hook (aligned
# with pi's 2026-12-15/16 feature set: summarize-only memory briefing over a
# retrieval-only memory_query, plus semantic skill ranking with skill_view
# pointers). The tool-ranking half has no hermes equivalent; deferred tools
# load on demand via tool_search/tool_describe (no plugin pre-activation
# API). No capability grants: the plugin only returns hook context and talks
# to the local ai-memory server + radiance (embed/summarize) over HTTP.
{pkgs, ...}: {
  services.hermes-agent.extraPlugins = [
    (pkgs.stdenvNoCC.mkDerivation {
      pname = "auto-recall";
      version = "0.2.0";
      src = ./auto-recall;
      installPhase = ''
        runHook preInstall
        mkdir -p $out
        cp plugin.yaml __init__.py $out/
        runHook postInstall
      '';
    })
  ];
}
