# self-review: pi-style periodic session self-review. post_llm_call gate
# (turn interval + user-correction/tool-failure signals) spends the turn's
# side_question_token on ctx.fork_session; the reviewer fork edits the repo
# skills under ../skills (never skill_manage, never commits). Replaces the
# built-in auxiliary.background_review fork, disabled in settings.nix.
{ pkgs, ... }:
{
  services.hermes-agent = {
    extraPlugins = [
      (pkgs.stdenvNoCC.mkDerivation {
        pname = "self-review";
        version = "0.1.0";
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
      # Needs the session-fork lease capability (declared in its manifest)
      # plus the core tools its reviewer fork may call: repo skill editing
      # (read/search/patch/write) and `git add -N` via terminal.
      granted_capabilities = [ "llm.session_fork" ];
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