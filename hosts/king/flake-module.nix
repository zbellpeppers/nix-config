# Definitions can be imported from a separate file like this one
{inputs, ...}: {
  flake.nixosConfigurations.king = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    specialArgs = {
      inherit inputs;
    };
    modules = [
      ./default.nix
      ../../desktop-envs/plasma
      ../../system
      {
        mySystem.username = "zachary";
        nixpkgs = {
          config = {
            allowUnfree = true;
            allowBroken = true;
          };
          overlays = [
            inputs.nix-vscode-extensions.overlays.default
            (final: prev: {
              xonsh = let
                myPython = prev.python3.override {
                  packageOverrides = pyFinal: pyPrev: {
                    xonsh = pyFinal.callPackage ../../modules/xonsh/unwrapped.nix {};
                  };
                };
              in
                # 2. We use the standard wrapper (your package.nix) with our custom Python
                prev.callPackage ../../modules/xonsh/package.nix {
                  python3 = myPython;
                };
            })
          ];
        };
      }

      inputs.home-manager.nixosModules.home-manager
      ({config, ...}: let
        username = config.mySystem.username;
      in {
        home-manager.useGlobalPkgs = true;
        home-manager.useUserPackages = true;
        home-manager.backupFileExtension = "bak";
        home-manager.users.${username} = import ../../home-manager/${username};
        home-manager.extraSpecialArgs = {
          inherit inputs;
        };
      })
      inputs.chaotic.nixosModules.default
      inputs.nix-index-database.nixosModules.nix-index
      inputs.nix-flatpak.nixosModules.nix-flatpak
      inputs.ragenix.nixosModules.default
      {
        environment.systemPackages = [inputs.ragenix.packages.x86_64-linux.default];
      }
    ];
  };
}
