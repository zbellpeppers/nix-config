{
  nixpkgs,
  inputs,
  ...
}:
let
  lib = nixpkgs.lib;
  modules = import ../modules;

  # machine-independent nixpkgs policy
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

        {
          home-manager = {
            useGlobalPkgs = true;
            useUserPackages = true;
            backupFileExtension = "bak";
            users.${username} = {
              imports =
                [
                  ../home-manager/${hostname}
                  inputs.hermes-agent.homeManagerModules.default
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
  hosts = {
    king = {
      hostname = "king";
      username = "zachary";
      desktop = "cosmic";

      overlays = [
        inputs.zed-extensions.overlays.default
        inputs.hermes-agent.overlays.default
        inputs.shed.overlays.default # pkgs.shed
        # CachyOS kernel variants (pinned overlay for binary cache)
        inputs.nix-cachyos-kernel.overlays.pinned
      ];

      extraModules = [
        inputs.nur.modules.nixos.default
        inputs.home-manager.nixosModules.home-manager
        inputs.nix-flatpak.nixosModules.nix-flatpak
        inputs.ragenix.nixosModules.default
        inputs.hermes-agent.nixosModules.default
        inputs.ai-memory.nixosModules.default
        # nix-locate wrapper using the prebuilt weekly DB (overrides
        # programs.nix-index.package via mkDefault)
        inputs.nix-index-database.nixosModules.default
        {
          environment.systemPackages = [
            inputs.ragenix.packages.x86_64-linux.default
          ];
        }
        inputs.globalprotect-openconnect.nixosModules.default
        inputs.shed.nixosModules.shed
        # TODO: relocate into hosts/king/ — registry lists modules only
        {
          programs.globalprotect-openconnect.enable = true;
        }
      ];
    };
  };
in
lib.mapAttrs (_: mkHost) hosts
