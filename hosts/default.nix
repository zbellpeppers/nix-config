{
  nixpkgs,
  inputs,
  ...
}:
let
  lib = nixpkgs.lib;
  modules = import ../modules;

  # Machine-independent nixpkgs policy (was an inline module in mkHost).
  nixpkgsPolicy = {
    nixpkgs.config.allowUnfree = true;
    nixpkgs.config.permittedInsecurePackages = [
      "pnpm-10.29.2"
      "electron-41.10.7" # Needed for trilium-desktop
    ];
  };

  mkHost =
    {
      hostname,
      username,
      system ? "x86_64-linux",
      desktop ? null,
      overlays ? [ ],
      extraModules ? [ ],
    }:
    assert lib.assertMsg (builtins.pathExists ../hosts/${hostname}) ''
      hosts/${hostname}/ does not exist (or is not tracked by git yet —
      run `git add -N hosts/${hostname}`)
    '';
    nixpkgs.lib.nixosSystem {
      inherit system;

      specialArgs = {
        inherit inputs hostname desktop modules;
      };

      modules = [
        nixpkgsPolicy
        { nixpkgs.overlays = overlays; }

        ../hosts/${hostname}
        ../system

        {
          home-manager = {
            useGlobalPkgs = true;
            useUserPackages = true;
            backupFileExtension = "bak";
            users.${username} = {
              imports =
                [
                  ../home-manager/${hostname}
                  inputs.zed-extensions.homeManagerModules.default
                ]
                ++ lib.optional (desktop != null) ../desktop-envs/${desktop}/home.nix;
            };
            extraSpecialArgs = {
              inherit inputs desktop hostname modules;
            };
          };
        }
      ]
      ++ lib.optional (desktop != null) ../desktop-envs/${desktop}/host.nix
      ++ extraModules;
    };

  # ---- host registry -----------------------------------------------------
  # One entry per machine. Everything machine-specific lives here or under
  # hosts/<hostname>/; the factory above stays generic.
  hosts = {
    king = {
      hostname = "king";
      username = "zachary";
      desktop = "cosmic";

      overlays = [
        inputs.zed-extensions.overlays.default
        inputs.shed.overlays.default # provides pkgs.shed for the NixOS/HM modules
        # CachyOS kernel variants as pkgs.cachyosKernels.* — pinned overlay
        # so kernel builds hit xddxdd's binary cache.
        inputs.nix-cachyos-kernel.overlays.pinned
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
        inputs.shed.nixosModules.shed
        # TODO: move this enable into hosts/king/programs/ (or network/) so
        # the registry only lists modules, never host policy.
        {
          programs.globalprotect-openconnect.enable = true;
        }
      ];
    };
  };
in
lib.mapAttrs (_: mkHost) hosts
