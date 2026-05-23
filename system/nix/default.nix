{
  pkgs,
  inputs,
  ...
}: {
  nix = {
    # Set specific nix path for nixd
    nixPath = ["nixpkgs=${inputs.nixpkgs}"];
    # Enable lix
    package = pkgs.lix;

    settings = {
      # Automatically reuse same links for multiple packages
      auto-optimise-store = true;

      # Uses binary Cache - Saves download time
      builders-use-substitutes = true;

      # allow sudo users to mark the following values as trusted
      allowed-users = ["@wheel"];
      trusted-users = ["@wheel"];
      accept-flake-config = true;

      # Prevents certain build items from being removed via nix-collect-garbage
      keep-derivations = true;
      keep-outputs = true;

      # Stops the constant git warnings
      warn-dirty = false;

      # Continue building derivations if something fails
      keep-going = true;
      log-lines = 20;

      # Enables Flakes and other experimental commands
      extra-experimental-features = [
        "flakes"
        "nix-command"
      ];

      # Automatic usage of --show-trace when a build error occurs
      show-trace = true;

      # Uses binary Cache - Saves download time
      substituters = [
        "https://cache.nixos.org"
        "https://nix-community.cachix.org"
        "https://attic.xuyh0120.win/lantian"
        "https://cache.garnix.io"
      ];

      trusted-public-keys = [
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "lantian:EeAUQ+W+6r7EtwnmYjeVwx5kOGEBpjlBfPlzGlTNvHc="
        "cache.garnix.io:CTFPyKSLcx5RMJKfLo5EEPUObbA78b0YQ2DTCJXqr9g="
      ];
    };
  };
}
