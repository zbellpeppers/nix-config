# tokenjuice CLI (https://github.com/vincentkoc/tokenjuice, npm: tokenjuice),
# built from the published npm tarball — see modules/tokenjuice/default.nix.
#
# Installed via services.hermes-agent.extraPackages, the one channel that
# reaches BOTH the user profile and the gateway unit PATH: the plugin shells
# out to `tokenjuice compact-shell-result` from inside the gateway process,
# so the binary must be on the unit's PATH (home.packages alone would miss
# it).
{
  pkgs,
  ...
}:

{
  services.hermes-agent.extraPackages = [
    (pkgs.callPackage ../../../../modules/tokenjuice { })
  ];
}
