{ pkgs, ... }:
{
  # Nushell is configured entirely through the portable .nu files below
  # (rc.xsh/aliases.xsh equivalents), which contain no Nix-specific content.
  # This makes them copy-able to non-Nix machines, e.g. Debian:
  #   scp ~/.config/nushell/{config,env}.nu wifebox:~/.config/nushell/
  # The NixOS-only bits (rebuild helpers, repo path) are guarded at runtime
  # inside config.nu by OS detection, so both machines can share the same
  # files and only this module needs to exist where Nix is in play.
  programs.nushell = {
    enable = true;
    package = pkgs.nushell;

    # Load home.sessionPath/sessionVariables for non-login starts (e.g. when
    # spawned from a desktop app).
    loadSessionVariables = true;

    envFile = {
      source = ./env.nu;
    };
    configFile = {
      source = ./config.nu;
    };
  };
}
