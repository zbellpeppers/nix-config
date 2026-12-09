# intelligent-tool-break: /break marks a stalled in-flight tool call broken
# without cancelling the turn; /break {note} rides the note into the broken
# result; /again reissues the call once. Catalog plugin pinned to the sha this
# hermes release's plugin-catalog ships (public edition: hooks only, no
# process kills, no host patching). Desktop-first: the app runs slash commands
# while a turn is live; the classic CLI queues them until the turn ends.
{ pkgs, ... }:
{
  services.hermes-agent.extraPlugins = [
    (pkgs.stdenvNoCC.mkDerivation {
      pname = "intelligent-tool-break";
      version = "1.3.6";
      src = pkgs.fetchFromGitHub {
        owner = "apoapostolov";
        repo = "hermes-agent-awesome-plugins";
        rev = "2d72584692123172705769b9de7fcee00af6a0d7"; # catalog pin
        hash = "sha256-XHnPffW8DBVe4YbDoqXR1Hbb4lZ2y7XZUMng6ayjUks=";
      };
      installPhase = ''
        runHook preInstall
        mkdir -p $out
        cp -r $src/public/intelligent-tool-break/. $out/
        runHook postInstall
      '';
    })
  ];
}