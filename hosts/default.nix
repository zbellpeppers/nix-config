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
                inputs.hermes-agent.homeManagerModules.default
                # provides programs.zed-editor-extensions (installs nix-built Zed extensions)
                inputs.nix-zed-extensions.homeManagerModules.default
              ]
              ++ nixpkgs.lib.optional (desktop != null) ../desktop-envs/${desktop}/home.nix;
            };
            extraSpecialArgs = {
              inherit inputs desktop hostname;
            };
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
      inputs.nix-cachyos-kernel.overlays.pinned
      # nix-zed-extensions builder functions (buildZedExtension / buildZedGrammar)
      (import (inputs.nix-zed-extensions + "/overlays"))
      # xonsh: Zed extension + xonsh-lsp (built with the builder functions above)
      (import ../overlays/xonsh.nix)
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
      inputs.hermes-agent.nixosModules.default
    ];
  };
}
