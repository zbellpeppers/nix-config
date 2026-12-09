# nix-agent — MCP server exposing NixOS/Home Manager operations (build, diff,
# eval_config, locate_option, check, generations, switch) against this flake.
# Complements mcp-nixos: nix-agent operates on the actual config, mcp-nixos
# handles package/option discovery.
#
# Policy 2026-12-09: agents MAY dry-activate and switch — dry-activate is the
# preferred verification (activates nothing); switch applies the config.
# privilegedAutomation grants zachary NOPASSWD for exactly:
#   nixos-rebuild dry-activate --flake /home/zachary/nix-config*
#   nixos-rebuild switch --flake /home/zachary/nix-config*
#   nixos-rebuild switch --rollback
#   nix-env -p /nix/var/nix/profiles/system --switch-generation *
#   /nix/var/nix/profiles/system/bin/switch-to-configuration switch
# boot/test are NOT in the bundle — they stay human (./rebuild.sh).
# The hermes gateway/backend units override upstream NoNewPrivileges=true
# (home-manager/king/hermes/default.nix) so agent sessions can escalate at
# all; without that override these rules are unreachable from Hermes.
# Sudoers audit + division detail: skill nix-verify.
#
# Update: bump the pinned tag in flake.nix, then
# `nix flake lock --update-input nix-agent`.
{
  programs.nix-agent = {
    enable = true;
    flake = /home/zachary/nix-config;
    privilegedAutomation = {
      enable = true;
      user = "zachary";
    };
  };
}