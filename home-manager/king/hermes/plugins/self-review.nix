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
        version = "0.2.3";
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
      # No allow_gateway_injection on purpose: the gate delivers the nudge as
      # pre_llm_call context, never as an injected user turn — user turns get
      # recorded as user-prompt observations by ai-memory and replayed by
      # session recovery, which compounded plugin control text into memory.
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