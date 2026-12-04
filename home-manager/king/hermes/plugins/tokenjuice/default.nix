{ pkgs, ... }:
let
  src = pkgs.fetchFromGitHub {
    owner = "vincentkoc";
    repo = "tokenjuice";
    rev = "v0.11.3";
    hash = "sha256-4mQf9It9SbDZZJR3gnTz50cMzcuYZMyBnvTTw7KB/RY=";
  };
in
{
  name = "tokenjuice";
  src = src;
  # Compacts successful terminal output before the model sees it. The repo is
  # a polyglot CLI; only the python integration is the hermes plugin. The
  # `tokenjuice` CLI itself is a separate HM module (../tokenjuice).
  plugin = pkgs.runCommand "tokenjuice" { } ''
    mkdir -p $out
    cp -r ${src}/src/python/tokenjuice_integrations/. $out/
  '';
}
