# deep-research — hand-packaged OpenClaw runtime plugin (route A).
#
# The ClawHub artifact (https://clawhub.ai/api/v1/packages/deep-research/download?version=0.1.0)
# is a legacy zip (not npm-pack), with no npm-shrinkwrap.json or package-lock.json — which the
# nix-openclaw runtime-plugin installer rejects. So we package it by hand, the same way
# lossless-claw is: one pinned zip + typebox placed under node_modules/ + the OpenClaw peer
# linked the same way the official installer does (node_modules/openclaw -> <gateway>/lib/openclaw).
#
# Bump = change version + both hashes (nix hash file <tarball>).
{
  pkgs,
  openclawPackage,
}:

let
  version = "0.1.0";
  pluginZip = pkgs.fetchurl {
    url = "https://clawhub.ai/api/v1/packages/deep-research/download?version=${version}";
    name = "deep-research-${version}.zip";
    hash = "sha256-aB1zGjpcmG7jaesqfiqB0/pIv5SZyI8GhjKCMTqebyY=";
  };
  typebox = pkgs.stdenvNoCC.mkDerivation {
    pname = "@sinclair-typebox";
    version = "0.34.48";
    src = pkgs.fetchurl {
      url = "https://registry.npmjs.org/@sinclair/typebox/-/typebox-0.34.48.tgz";
      hash = "sha256-817UtyKPn+qyrLeUWc2G/J53UitYXt7sz9ahcChWvgQ=";
    };
    sourceRoot = "package";
    nativeBuildInputs = [ pkgs.bash ];
    installPhase = "cp -r . $out";
  };
in
pkgs.stdenvNoCC.mkDerivation {
  pname = "openclaw-plugin-deep-research";
  inherit version;
  src = pluginZip;
  dontUnpack = true;
  nativeBuildInputs = [ pkgs.unzip pkgs.jq ];
  installPhase = ''
    mkdir -p $out/src
    unzip -q $src -d $out/src
    cp -r $out/src/package/. $out/
    rm -rf $out/src
    # Runtime dependency (the only one: typebox has no deps of its own)
    mkdir -p $out/node_modules/@sinclair
    cp -r ${typebox} $out/node_modules/@sinclair/typebox
    # OpenClaw peer (dist/index.js does: import("openclaw/plugin-sdk/..."))
    mkdir -p $out/node_modules
    ln -s ${openclawPackage}/lib/openclaw $out/node_modules/openclaw
    # The ClawHub zip ships openclaw.plugin.json with NO contracts.tools, which
    # makes the gateway silently reject every tool at registration time
    # (registerTool: "plugin must declare contracts.tools before registering
    # agent tools"). Declare the 7 tool names the plugin registers so the
    # manifest matches reality (same pattern lossless-claw uses).
    ${pkgs.jq}/bin/jq '.contracts = {tools: [
      "deep_research_create",
      "deep_research_list",
      "deep_research_get",
      "deep_research_update",
      "deep_research_focus",
      "deep_research_add_resource",
      "deep_research_add_synthesis"
    ]}' $out/openclaw.plugin.json > $out/openclaw.plugin.json.tmp \
      && mv $out/openclaw.plugin.json.tmp $out/openclaw.plugin.json
  '';
}
