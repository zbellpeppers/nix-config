# Plugin allow-list + per-plugin module imports. Each plugins/<name>.nix is
# an HM module contributing its extraPlugins derivation (listOf options
# concatenate across modules) plus settings.plugins.entries grants and
# companion binaries.
#
# The enabled/disabled lists below are their SINGLE declaration site — the
# settings deep-merge REPLACES lists (see settings.nix header).
{ ... }:
{
  imports = [
    ./advanced-delegation.nix
    ./auto-recall.nix
    ./rtk-rewrite.nix
    ./self-review.nix
    ./intelligent-tool-break.nix
  ];

  services.hermes-agent.settings.plugins = {
    # plugins.enabled is the allow-list; plugins.disabled wins over it. Nix
    # owns these lists — activation replaces the desktop app's runtime
    # toggles. Bundled backends/platforms auto-load regardless. Flat-tree
    # plugins key on their manifest name, not the nix-managed-* symlink name.
    enabled = [
      "hermes-mobile-app-connector"
      "disk-cleanup"
      "security-guidance"
      "advanced-delegation"
      "auto-recall"
      "rtk-rewrite"
      "self-review"
      "intelligent-tool-break"
    ];
    disabled = [
      "google"
      "qqbot"
      "weixin"
    ];
  };
}