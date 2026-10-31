{
  nixpkgs,
  inputs,
  ...
}:
let
  inherit (inputs)
    home-manager
    nix-cachyos-kernel
    nix-flatpak
    nix-index-database
    nix-vscode-extensions
    nur
    plasma-manager
    zen-browser
    openclaw
    ;

  # Flake inputs exposed by name to all modules
  flakeInputs = {
    inherit
      home-manager
      nix-cachyos-kernel
      nix-flatpak
      nix-index-database
      nix-vscode-extensions
      nur
      plasma-manager
      zen-browser
      openclaw
      ;
  };

  # myOverlays = import ../overlays {inherit inputs;};

  mkHost =
    {
      hostname,
      username,
      system ? "x86_64-linux",
      desktop ? null,
      modules ? [ ],
      overlays ? [ ],
    }:
    nixpkgs.lib.nixosSystem {
      inherit system;

      specialArgs = {
        inherit inputs;
      }
      // flakeInputs;

      modules = [
        ../hosts/${hostname}
        ../system

        # External modules
        home-manager.nixosModules.home-manager
        nix-index-database.nixosModules.nix-index
        nix-flatpak.nixosModules.nix-flatpak
        openclaw.nixosModules.default

        # Nixpkgs configuration
        {
          nixpkgs = {
            config = {
              allowUnfree = true;
              permittedInsecurePackages = [
                "pnpm-10.29.2"
                "electron-41.10.7" # Needed for trilium-desktop
              ];
            };
            inherit overlays;
          };
        }

        # Home-manager configuration
        {
          home-manager = {
            useGlobalPkgs = true;
            useUserPackages = true;
            backupFileExtension = "bak";
            users.${username} = import ../home-manager/${hostname};
            extraSpecialArgs = {
              inherit inputs;
            }
            // flakeInputs;
          };
        }
      ]
      ++ nixpkgs.lib.optional (desktop != null) ../desktop-envs/${desktop}
      ++ modules;
    };
in
{
  # Main rig
  king = mkHost {
    hostname = "king";
    username = "zachary";
    desktop = "plasma";

    overlays = [
      nix-vscode-extensions.overlays.default
      nix-cachyos-kernel.overlays.default
      (final: prev: {
        trilium-desktop = prev.callPackage ../modules/trilium/package.nix { };
      })
      openclaw.overlays.default
    ];

    modules = [
      nur.modules.nixos.default
      {
        environment.systemPackages = [
        ];
      }
    ];
  };
}
