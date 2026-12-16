# self-review: pi-style periodic session self-review — inline capture. The gate
# nudges the parent session (pre_llm_call context, never a user turn); the
# parent captures durable lessons itself within pi's version-D three-question
# checklist — repo skills under ../skills, ai-memory pages via its own MCP
# tools, INDEX.md fixes — and may commit and push its OWN limited edits (never
# ./rebuild.nu, never sudo). The watermark is stamped post-capture with adaptive
# backoff (a no-change streak doubles the interval, capped ×2).
#
# Since 0.3.0 the plugin needs NO grants: the 0.2.x fork design (parent picks a
# scope, a background fork captures) was the two-stage shape pi replaced on
# 2026-12-11 (pi ab3e3372) — llm.session_fork, fork_tools and
# allow_gateway_injection are gone with it, so there is no
# settings.plugins.entries.self-review block. Replaces the built-in
# auxiliary.background_review fork (disabled in settings.nix).
{pkgs, ...}: {
  services.hermes-agent.extraPlugins = [
    (pkgs.stdenvNoCC.mkDerivation {
      pname = "self-review";
      version = "0.3.0";
      src = ./self-review;
      installPhase = ''
        runHook preInstall
        mkdir -p $out
        cp plugin.yaml __init__.py $out/
        runHook postInstall
      '';
    })
  ];
}