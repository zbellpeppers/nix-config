{ inputs, ... }: {
  imports = [
    inputs.nixos-update-notifier.homeManagerModules.default
  ];

  services.nixos-update-notifier = {
    enable = true;
    flakePath = "/home/zachary/nix-config";
    hostAttr = "king";

    interval = 21600; # seconds (6h)
    notify = true;
  };
}
