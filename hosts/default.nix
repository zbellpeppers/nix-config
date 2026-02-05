{
  nixpkgs,
  inputs,
  ...
}: let
  lib = import ../lib/mkHost.nix {inherit nixpkgs inputs;};
  myOverlays = import ../overlays {inherit inputs;};
in {
  # Your Main Rig
  king = lib {
    hostname = "king";
    username = "zachary";
    desktop = "plasma";
    overlays = [
      inputs.nur.overlays.default
      inputs.nix-vscode-extensions.overlays.default
      # myOverlays.xonsh
    ];
    modules = [
      {
        environment.systemPackages = [
          inputs.ragenix.packages.x86_64-linux.default
        ];
      }
    ];
  };
}
