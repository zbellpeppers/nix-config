{ inputs, pkgs, ... }:
{
  nix = {
    package = pkgs.lixPackageSets.stable.lix;

    settings = {
      # Allow the nixpkgs 27.05 internals' `or`-as-identifier usage (lib/trivial.nix,
      # lib/default.nix, lib/options.nix) — Lix 2.95 deprecates it; user code is clean.
      deprecated-features = [ "or-as-identifier" ];

      # Automatically reuse same links for multiple packages
      auto-optimise-store = true;

      # allow sudo users to mark the following values as trusted
      allowed-users = [ "@wheel" ];
      trusted-users = [ "@wheel" ];

      # Enables Flakes and other experimental commands
      experimental-features = [
        "flakes"
        "lix-custom-sub-commands"
        "nix-command"
      ];

      # Set parallel http connections
      http-connections = 50;

      # Prevents derivations from being removed via nix-collect-garbage
      keep-derivations = true;

      # Continue building derivations if something fails
      keep-going = true;

      # Set a specific nix path for nixd
      nix-path = [ "nixpkgs=${inputs.nixpkgs}" ];

      # Automatic usage of --show-trace when a build error occurs
      show-trace = true;

      # Uses binary Cache - Saves download time
      substituters = [
        "https://cache.nixos.org"
        "https://nix-community.cachix.org"
        "https://cache.lantian.pub/lantian" # nix cachyos kernels
      ];

      trusted-public-keys = [
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ=" # nix cachyos kernels
      ];
    };
  };
}
