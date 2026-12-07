# nix-agent — MCP server exposing NixOS/Home Manager operations (build, diff,
# eval_config, locate_option, check, generations) against this flake.
# Complements mcp-nixos: nix-agent operates on the actual config, mcp-nixos
# handles package/option discovery.
#
# Low-trust install ON PURPOSE: privilegedAutomation stays off, so
# dry-activate/switch/rollback need a sudo password and fail cleanly from
# agent sessions — activation stays human-only (AGENTS.md, skill nix-verify).
# The `flake` pin just sets NIX_AGENT_FLAKE on the wrapped binary
# (anti-footgun, not a security boundary).
#
# Update: bump the pinned tag in flake.nix, then
# `nix flake lock --update-input nix-agent`.
{
  programs.nix-agent = {
    enable = true;
    flake = /home/zachary/nix-config;
  };
}