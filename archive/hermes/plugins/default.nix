# Plugin allow-list + per-plugin module imports. Each plugins/<name>.nix is
# an HM module contributing its own extraPlugins derivation (listOf options
# concatenate across modules) plus any settings.plugins.entries grants and
# companion binaries it needs.
#
# The enabled/disabled lists below are their SINGLE declaration site: the
# settings option deep-merges via lib.recursiveUpdate, which REPLACES lists —
# a second declaration elsewhere would silently win by module order.
{ ... }:
{
  imports = [
    ./advanced-delegation.nix
    ./rtk-rewrite.nix
    ./self-review.nix
    ./intelligent-tool-break.nix
  ];

  services.hermes-agent.settings.plugins = {
    # Plugins are opt-in: plugins.enabled is the allow-list, plugins.disabled
    # wins over it. Nix owns these lists — activation replaces the desktop
    # app's runtime toggles. Bundled backends/platforms auto-load regardless.
    # Flat-tree plugins key on their manifest name (not the nix-managed-*
    # symlink name); the per-plugin derivations live in the imported files.
    enabled = [
      "hermes-mobile-app-connector"
      "disk-cleanup"
      "security-guidance"
      "advanced-delegation"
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