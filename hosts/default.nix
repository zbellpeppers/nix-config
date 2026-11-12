{
  nixpkgs,
  inputs,
  ...
}:
let
  # Flake inputs exposed by name to all modules.
  # Single source of truth: keys here must match `inputs.<name>` from flake.nix,
  # and module references below go through this attrset.
  flakeInputs = {
    home-manager = inputs.home-manager;
    nix-flatpak = inputs.nix-flatpak;
    nix-index-database = inputs.nix-index-database;
    nur = inputs.nur;
    plasma-manager = inputs.plasma-manager;
    zen-browser = inputs.zen-browser;
    globalprotect-openconnect = inputs.globalprotect-openconnect;
    ragenix = inputs.ragenix;
    cosmic-nightlight = inputs.cosmic-nightlight;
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
            users.${username} = {
              imports = [
                ../home-manager/${hostname}
                ../home-manager/${hostname}/desktop-envs/${desktop}
              ];
            };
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
      flakeInputs.nur.modules.nixos.default
      flakeInputs.home-manager.nixosModules.home-manager
      flakeInputs.nix-index-database.nixosModules.nix-index
      flakeInputs.nix-flatpak.nixosModules.nix-flatpak
      flakeInputs.ragenix.nixosModules.default
      flakeInputs.cosmic-nightlight.nixosModules.default
      {
        environment.systemPackages = [
          flakeInputs.ragenix.packages.x86_64-linux.default
        ];
      }
      flakeInputs.globalprotect-openconnect.nixosModules.default
      {
        programs.globalprotect-openconnect.enable = true;
      }
    ];
  };
}
