# rtk-rewrite: pre_tool_call adapter rewriting terminal commands through
# `rtk rewrite` (upstream installer: rtk init --agent hermes). Thin Python
# shim — all rewrite logic is in the rtk binary. Pinned to the v1.3.0 tag
# modules/rtk builds; same tree, so the fetch hash matches that module's src.
{ modules, pkgs, ... }:
{
  services.hermes-agent = {
    # The binary the plugin shells out to must ride along: the gateway's
    # curated PATH omits nix profiles (skill hermes-config — the triad:
    # derivation + allow-list entry + binary).
    extraPackages = [
      (pkgs.callPackage modules.rtk { })
    ];

    extraPlugins = [
      (pkgs.stdenvNoCC.mkDerivation {
        pname = "rtk-rewrite";
        version = "0.1.0"; # plugin manifest version, not the rtk release
        src = pkgs.fetchFromGitHub {
          owner = "rtk-ai";
          repo = "rtk";
          rev = "b3693b49c56ce2bf8d6529600a8a586345a6f226"; # tag v1.3.0
          hash = "sha256-xLHs8+kw9hSGbenKBryCSpkLsYB5LseqBpLV/XCyAd0=";
        };
        installPhase = ''
          runHook preInstall
          mkdir -p $out
          cp -r $src/hooks/hermes/rtk-rewrite/. $out/
          runHook postInstall
        '';
      })
    ];
  };
}