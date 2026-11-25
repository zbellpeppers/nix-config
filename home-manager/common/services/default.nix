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
    ];

    interval = 10800; # seconds (3h)
    notify = true;
  };
}
