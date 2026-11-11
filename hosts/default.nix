{
  nixpkgs,
  inputs,
  ...
}:
let
  inherit (inputs)
    home-manager
    nix-flatpak
    nix-index-database
    nur
    plasma-manager
    zen-browser
    globalprotect-openconnect
    ragenix
    ;

  # Flake inputs exposed by name to all modules
  flakeInputs = {
    inherit
      home-manager
      nix-flatpak
      nix-index-database
      nur
      plasma-manager
      zen-browser
      globalprotect-openconnect
      ragenix
      ;
  };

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
      (import ../overlays/goose.nix)
      (import ../overlays/path-of-building.nix)
    ];

    modules = [
      nur.modules.nixos.default
      home-manager.nixosModules.home-manager
      nix-index-database.nixosModules.nix-index
      nix-flatpak.nixosModules.nix-flatpak
      ragenix.nixosModules.default
      {
        environment.systemPackages = [
          ragenix.packages.x86_64-linux.default
        ];
      }
      globalprotect-openconnect.nixosModules.default
      {
        programs.globalprotect-openconnect.enable = true;
      }
    ];
  };
}
