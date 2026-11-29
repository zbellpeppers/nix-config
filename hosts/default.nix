{
  nixpkgs,
  inputs,
  ...
}:
let
  modules = import ../modules;
  mkHost =
    {
      hostname,
      username,
      system ? "x86_64-linux",
      desktop ? null,
      extraModules ? [ ],
      overlays ? [ ],
    }:
    nixpkgs.lib.nixosSystem {
      inherit system;

      specialArgs = {
        inherit
          inputs
          desktop
          hostname
          modules
          ;
      }
      // modules;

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
                inputs.shed.homeModules.shed
                inputs.hermes-agent.homeManagerModules.default
              ]
              ++ nixpkgs.lib.optional (desktop != null) ../desktop-envs/${desktop}/home.nix;
            };
            extraSpecialArgs = {
              inherit inputs desktop hostname;
            };
            sharedModules = [ inputs.zed-extensions.homeManagerModules.default ];
          };
        }
      ]
      ++ nixpkgs.lib.optional (desktop != null) ../desktop-envs/${desktop}/host.nix
      ++ extraModules;
    };
in
{
  # Main rig
  king = mkHost {
    hostname = "king";
    username = "zachary";
    desktop = "cosmic";

    overlays = [
      # (import ../overlays/rust-app-deps.nix)
      inputs.zed-extensions.overlays.default
      inputs.shed.overlays.default
      inputs.nix-cachyos-kernel.overlays.pinned
      (final: prev: {
        inherit (prev.lixPackageSets.stable)
          nixpkgs-review
          nix-eval-jobs
          nix-fast-build
          colmena
          ;
      })
    ];

    extraModules = [
      inputs.nur.modules.nixos.default
      inputs.home-manager.nixosModules.home-manager
      inputs.nix-flatpak.nixosModules.nix-flatpak
      inputs.ragenix.nixosModules.default
      {
        environment.systemPackages = [
          inputs.ragenix.packages.x86_64-linux.default
        ];
      }
      inputs.globalprotect-openconnect.nixosModules.default
      {
        programs.globalprotect-openconnect.enable = true;
      }
      inputs.shed.nixosModules.shed
      inputs.hermes-agent.nixosModules.default
    ];
  };
}
