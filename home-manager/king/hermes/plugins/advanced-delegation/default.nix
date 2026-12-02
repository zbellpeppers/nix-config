{ pkgs, ... }:
let
  # Official NousResearch plugins repo; this plugin lives in a subdir.
  official = pkgs.fetchFromGitHub {
    owner = "NousResearch";
    repo = "hermes-official-plugins";
    rev = "610da681bc9d1ce86b7ce600ace33d3e614d09c9";
    hash = "sha256-Jdq7RHXyyBrXOdItVBLtXYbY/okv5hKpddZA2h1Yf8k=";
  };
in
{
  name = "advanced-delegation";
  src = official;
  # Extra delegate_task modes (model/profile routes).
  plugin = pkgs.runCommand "advanced-delegation" { } ''
    mkdir -p $out
    cp -r ${official}/advanced-delegation/. $out/
  '';
}
