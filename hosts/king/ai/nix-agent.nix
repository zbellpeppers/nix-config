# nix-agent — MCP server exposing NixOS/Home Manager operations (build, diff,
# eval_config, locate_option, check, generations, switch) against this flake.
# Complements mcp-nixos: nix-agent operates on the actual config, mcp-nixos
# handles package/option discovery.
#
# Policy: activation is human-only (./rebuild.sh from a foot terminal);
# agents verify rootless (eval smoke, build, diff, check). The former
# privilegedAutomation NOPASSWD bundle was removed with the hermes retirement
# (2026-12) — it existed to let agent sessions escalate for switch/dry-
# activate, and sudo from agent sessions is blocked regardless.
# Sudoers audit + division detail: skill nix-verify.
#
# Update: bump the pinned tag in flake.nix, then
# `nix flake lock --update-input nix-agent`.
{
  programs.nix-agent = {
    enable = true;
    flake = /home/zachary/nix-config;
  };
}