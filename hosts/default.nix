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
            environment.systemPackages = [inputs.ragenix.packages.${system}.default];
          }

          inputs.home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.backupFileExtension = "bak";
            home-manager.users.${username} = import ../home-manager/${hostname};
            home-manager.extraSpecialArgs = {
              inherit inputs;
            };
          }
          inputs.chaotic.nixosModules.default
          inputs.nix-index-database.nixosModules.nix-index
          inputs.nix-flatpak.nixosModules.nix-flatpak
          inputs.ragenix.nixosModules.default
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
        age.identityPaths = [
          "/home/zachary/.ssh/id_ed25519"
          "/etc/ssh/ssh_host_ed25519_key"
        ];
      }
    ];
    overlays = [
      inputs.nix-vscode-extensions.overlays.default
      (final: prev: {
        xonsh = let
          myPython = prev.python3.override {
            packageOverrides = pyFinal: pyPrev: {
              xonsh = pyFinal.callPackage ../modules/xonsh/unwrapped.nix {};
            };
          };
        in
          # 2. We use the standard wrapper (your package.nix) with our custom Python
          prev.callPackage ../modules/xonsh/package.nix {
            python3 = myPython;
          };
      })
    ];
  };
}
