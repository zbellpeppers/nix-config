{ inputs, ... }:
{
  nix = {
    settings = {
      # Set a specific nix path for nixd
      nix-path = [ "nixpkgs=${inputs.nixpkgs}" ];

      # Automatically reuse same links for multiple packages
      auto-optimise-store = true;

      # Uses binary Cache - Saves download time
      builders-use-substitutes = true;

      # allow sudo users to mark the following values as trusted
      allowed-users = [ "@wheel" ];
      trusted-users = [ "@wheel" ];
      accept-flake-config = true;

      # Prevents derivations from being removed via nix-collect-garbage
      keep-derivations = true;

      # Stops the constant git warnings
      warn-dirty = false;

      # Continue building derivations if something fails
      keep-going = true;
      log-lines = 25;

      # Enables Flakes and other experimental commands
      experimental-features = [
        "blake3-hashes"
        "ca-derivations"
        "flakes"
        "nix-command"
        "recursive-nix"
      ];

      # Ensures that the result of Nix expressions is fully determined by explicitly declared inputs, and not influenced by external state
      pure-eval = true;

      # Automatic usage of --show-trace when a build error occurs
      show-trace = true;

      # Uses binary Cache - Saves download time
      substituters = [
        "https://cache.nixos.org"
        "https://nix-community.cachix.org"
      ];

      trusted-public-keys = [
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      ];
    };
  };
}
