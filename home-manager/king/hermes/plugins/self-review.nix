# self-review: pi-style periodic session self-review — parent-gated reviewer
# fork. The gate nudges the parent session, which picks one of three scopes
# (skills-only / memory-only / both) for the fork; the fork edits repo skills
# under ../skills and ai-memory via the CLI (never skill_manage, never commits).
# Replaces the built-in auxiliary.background_review fork (disabled in
# settings.nix).
{ pkgs, ... }:
{
  services.hermes-agent = {
    extraPlugins = [
      (pkgs.stdenvNoCC.mkDerivation {
        pname = "self-review";
        version = "0.2.6";
        src = ./self-review;
        installPhase = ''
          runHook preInstall
          mkdir -p $out
          cp plugin.yaml __init__.py $out/
          runHook postInstall
        '';
      })
    ];

    settings.plugins.entries.self-review = {
      granted_capabilities = [ "llm.session_fork" ];
      # 0.2.6 hybrid completion delivery: on fork completion the plugin pings
      # the parent with ONE short injected line (gated by this flag) so the
      # report lands as context on the next turn instead of waiting for the
      # user. The report BODY still rides the pre_llm_call context channel —
      # never a persisted user turn — so the ai-memory compounding bug (user
      # turns recorded as observations and replayed by session recovery) cannot
      # recur: the ping is one-shot and carries no report text.
      allow_gateway_injection = true;
      # Must match FORK_TOOLS in ./self-review/__init__.py: the fork's
      # whitelist is the tools it NAMES ∩ this allow-list (host builds it as
      # own-tools ∩ operator grant); either side alone yields a tool-less fork.
      fork_tools = [
        "read_file"
        "search_files"
        "patch"
        "write_file"
        "terminal"
      ];
    };
  };
}