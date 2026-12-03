{ pkgs, ... }:
let
  # Rewrites terminal commands through the `rtk` binary (on PATH) before
  # execution. Pinned to the marketplace commit.
  src = pkgs.fetchFromGitHub {
    owner = "kerrz2020";
    repo = "hermes-rtk-rewrite";
    rev = "4c5f8a5abdfd7980cba5ef02df86b8efe52c00d6";
    hash = "sha256-WQbdijsQsWsROVDR2Npwx/IGTQdbNxO4CzNkjwpRS/k=";
  };
in
{
  name = "rtk-rewrite";
  src = src;
  # The desktop/ subdir is linked into $HERMES_HOME/desktop-plugins by
  # zzLinkRtkRewriteDesktop in the main module.
  plugin = pkgs.runCommand "rtk-rewrite" { } ''
    mkdir -p $out
    cp -r ${src}/. $out/
  '';
}
