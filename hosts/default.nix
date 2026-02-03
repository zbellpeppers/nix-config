{
  nixpkgs,
  inputs,
  ...
}: let
  mkHost = {
    hostname,
    username,
    system ? "x86_64-linux",
    desktop ? "plasma",
    modules ? [],
    overlays ? [],
  }:
    nixpkgs.lib.nixosSystem {
      specialArgs = {
        inherit inputs;
      };
      inherit system;
      modules =
        [
          ./${hostname}
          ../desktop-envs/${desktop}
          ../system
          inputs.home-manager.nixosModules.home-manager
          inputs.nix-index-database.nixosModules.nix-index
          inputs.nix-flatpak.nixosModules.nix-flatpak
          inputs.ragenix.nixosModules.default
          {
            nixpkgs = {
              config = {
                allowUnfree = true;
                allowBroken = true;
                permittedInsecurePackages = [
                  "qtwebengine-5.15.19"
                ];
              };
              overlays = overlays;
            };
          }
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.backupFileExtension = "bak";
            home-manager.users.${username} = import ../home-manager/${hostname};
            home-manager.extraSpecialArgs = {
              inherit inputs;
            };
          }
        ]
        ++ modules;
    };
in {
  king = mkHost {
    hostname = "king";
    username = "zachary";
    desktop = "plasma";
    modules = [
      {
        environment.systemPackages = [
          inputs.ragenix.packages.x86_64-linux.default
        ];
      }
    ];
    overlays = [
      inputs.nix-vscode-extensions.overlays.default
      inputs.nur.overlays.default
      (final: prev: {
        xonsh = let
          myPython = prev.python3.override {
            packageOverrides = pyFinal: pyPrev: {
              xonsh = pyFinal.callPackage ../modules/xonsh/unwrapped.nix {};
            };
          };
        in
          # Your custom wrapper logic
          prev.callPackage ../modules/xonsh/package.nix {
            python3 = myPython;
          };
      })
    ];
  };
}
