{
  inputs,
  pkgs,
  ...
}: {
  nix = {
    settings = {
      # wheel users may nix build
      allowed-users = ["@wheel"];
      trusted-users = ["@wheel"];

      experimental-features = [
        "blake3-hashes"
        "flakes"
        "nix-command"
        "recursive-nix"
      ];

      http-connections = 50;
      keep-derivations = true;
      keep-going = true;
      nix-path = ["nixpkgs=${inputs.nixpkgs}"]; # for nixd
      show-trace = true;
      substituters = [
        "https://cache.nixos.org"
        "https://nix-community.cachix.org"
        "https://cache.lantian.pub/lantian"
      ];
      trusted-public-keys = [
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
      ];

      # Store hygiene: dedupe identical paths across toolchains/fleets
      auto-optimise-store = true;
    };

    # Garbage-collect weekly with a 30-day window so in-progress builds
    # and recent generations stay safe.
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };
  };

  environment.systemPackages = with pkgs; [
    nix-output-monitor # readable build progress (nom)
  ];
}
