# tokenjuice — token-aware output reduction for shell commands
# (https://github.com/vincentkoc/tokenjuice, npm: tokenjuice).
#
# Topology:
#   * Built from the published npm tarball — see modules/tokenjuice/default.nix.
#   * Installed via `services.hermes-agent.extraPackages`, which the hermes
#     module wires into BOTH the user profile (home.packages) and the gateway
#     unit PATH. The tokenjuice plugin shells out to
#     `tokenjuice compact-shell-result` from inside the gateway process, so
#     the binary must be reachable from the unit's PATH, not just the shell.
#
# Adding it to home.packages directly would also work for shells, but the
# unit PATH would not get it — extraPackages is the one channel that covers
# both and keeps the CLI managed with the rest of the agent surface.
{
  pkgs,
  ...
}:

{
  services.hermes-agent.extraPackages = [
    (pkgs.callPackage ../../../../modules/tokenjuice { })
  ];
}
