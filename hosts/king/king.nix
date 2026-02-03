{inputs, ...}: {
  imports = [
    ../../desktop-envs/plasma
    ../../system
    ./default.nix

    inputs.home-manager.nixosModules.home-manager
    inputs.nix-index-database.nixosModules.nix-index
    inputs.nix-flatpak.nixosModules.nix-flatpak
    inputs.ragenix.nixosModules.default
  ];

  mySystem.username = "zachary";

  nixpkgs = {
    config = {
      allowUnfree = true;
      allowBroken = true;
    };
    overlays = [
      inputs.nix-vscode-extensions.overlays.default
      inputs.nur.overlays.default
      (final: prev: {
        xonsh = let
          myPython = prev.python3.override {
            packageOverrides = pyFinal: pyPrev: {
              xonsh = pyFinal.callPackage ../../modules/xonsh/unwrapped.nix {};
            };
          };
        in
          # Your custom wrapper logic
          prev.callPackage ../../modules/xonsh/package.nix {
            python3 = myPython;
          };
      })
    ];
  };

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "bak";
    users."zachary" = import ../../home-manager/zachary;
    extraSpecialArgs = {
      inherit inputs;
    };
  };

  environment.systemPackages = [
    inputs.ragenix.packages.x86_64-linux.default
  ];
}
