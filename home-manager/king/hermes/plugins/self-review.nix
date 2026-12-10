# self-review: pi-style periodic session self-review — the reviewer fork
# edits repo skills under ../skills (never skill_manage, never commits).
# Replaces the built-in auxiliary.background_review fork (disabled in
# settings.nix).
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