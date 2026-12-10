# Catalog plugin pinned to the sha this hermes release's plugin-catalog
# ships. Public edition (src below): hooks only — no process kills, no host
# patching.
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