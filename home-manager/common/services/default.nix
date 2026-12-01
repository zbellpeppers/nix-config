{ inputs, ... }: {
  imports = [
    inputs.nixos-update-notifier.homeManagerModules.default
  ];

  services.nixos-update-notifier = {
    enable = true;
    flakePath = "/home/zachary/nix-config";
    hostAttr = "king";

    # Only check for nixos unstable updates
    updateInputs = [
      "nixpkgs"
      "nixos-update-notifier"
      "nix-hermes-agent"
    ];

    interval = 21600; # seconds (6h)
    notify = true;
  };
}
