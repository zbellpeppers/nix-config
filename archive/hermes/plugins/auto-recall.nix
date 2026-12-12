# auto-recall: mem0-style per-turn ai-memory recall — the memory half of
# pi's auto-recall extension ported to a hermes pre_llm_call hook (the
# tool-ranking half has no hermes equivalent; deferred tools load on demand
# via tool_search/tool_describe). No capability grants: the plugin only
# returns hook context and talks to the local ai-memory server over HTTP.
{ pkgs, ... }:
{
  services.hermes-agent.extraPlugins = [
    (pkgs.stdenvNoCC.mkDerivation {
      pname = "auto-recall";
      version = "0.1.0";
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