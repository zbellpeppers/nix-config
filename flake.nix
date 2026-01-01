{
  description = "NixOS + Home Manager Configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-vscode-extensions.url = "github:nix-community/nix-vscode-extensions";
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      # IMPORTANT: we're using "libgbm" and is only available in unstable so ensure
      # to have it up-to-date or simply don't specify the nixpkgs input
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixpkgs-master.url = "github:NixOS/nixpkgs/master";
    chaotic.url = "github:chaotic-cx/nyx/nyxpkgs-unstable";
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = {
    self,
    nixpkgs,
    ...
  } @ inputs: {
    nixosConfigurations = {
      king = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = {
          inherit inputs;
          flake = self;
        };
        modules = [
          ./hosts/king
          ./desktop-envs/plasma
          ./system
          {
            nixpkgs = {
              config = {
                allowUnfree = true;
                allowBroken = true;
                permittedInsecurePackages = [
                  "qtwebengine-5.15.19"
                ];
              };
              overlays = [
                inputs.nix-vscode-extensions.overlays.default
              ];
            };
          }
          # Home Manager configuration
          inputs.home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.backupFileExtension = "backup_03";
            home-manager.users."zachary" = import ./home-manager/king;
            home-manager.extraSpecialArgs = {
              inherit inputs;
              flake = self;
            };
          }
          inputs.chaotic.nixosModules.default
          inputs.nix-index-database.nixosModules.nix-index
        ];
        # ++ modules;
      };
    };
  };
}
