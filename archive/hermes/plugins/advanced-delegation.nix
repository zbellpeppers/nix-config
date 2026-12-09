# Advanced Delegation: model_map / profile_routes backends for delegate_task
# (the routes ladder lives in settings.nix under delegation.*). Catalog plugin
# pinned to the sha this hermes release's plugin-catalog ships; the repo keeps
# it in a subdirectory, but extraPlugins wants plugin.yaml + __init__.py at
# the package root.
{ pkgs, ... }:
{
  services.hermes-agent.extraPlugins = [
    (pkgs.stdenvNoCC.mkDerivation {
      pname = "advanced-delegation";
      version = "1.2.0";
      src = pkgs.fetchFromGitHub {
        owner = "NousResearch";
        repo = "hermes-official-plugins";
        rev = "610da681bc9d1ce86b7ce600ace33d3e614d09c9";
        hash = "sha256-Jdq7RHXyyBrXOdItVBLtXYbY/okv5hKpddZA2h1Yf8k=";
      };
      installPhase = ''
        runHook preInstall
        mkdir -p $out
        cp -r $src/advanced-delegation/. $out/
        runHook postInstall
      '';
    })
  ];
}