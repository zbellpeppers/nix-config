# nix-agent — MCP server exposing NixOS/Home Manager operations (build, diff,
# eval_config, locate_option, check, generations, switch) against this flake.
# Complements mcp-nixos: nix-agent operates on the actual config, mcp-nixos
# handles package/option discovery.
#
# Policy (2026-12-09): agent-run activation restored — agents verify with
# dry-activate and apply with switch (confirm a switch Zachary hasn't asked
# for; soul.md). privilegedAutomation emits the NOPASSWD sudoers rules for
# dry-activate/switch/rollback pinned to this flake. The rules only work if
# the server resolves `sudo` to the setuid wrapper: the pi mcp config
# (home-manager/king/pi/default.nix) prepends /run/wrappers/bin to its PATH —
# the store sudo at /run/current-system/sw/bin is not setuid-capable.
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