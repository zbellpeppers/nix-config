{
  nixpkgs,
  inputs,
  ...
}: let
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

  mkHost = {
    hostname,
    username,
    system ? "x86_64-linux",
    desktop ? null,
    overlays ? [],
    extraModules ? [],
  }:
    assert lib.assertMsg (builtins.pathExists ../hosts/${hostname}) ''
      hosts/${hostname}/ does not exist (or is not tracked by git yet —
      run `git add -N hosts/${hostname}`)
    '';
      nixpkgs.lib.nixosSystem {
        inherit system;

        specialArgs = {
          inherit
            inputs
            hostname
            desktop
            modules
            ;
        };

        modules =
          [
            nixpkgsPolicy
            {nixpkgs.overlays = overlays;}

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
                    ]
                    ++ lib.optional (desktop != null) ../desktop-envs/${desktop}/home.nix;
                };
                extraSpecialArgs = {
                  inherit
                    inputs
                    desktop
                    hostname
                    modules
                    ;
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
      desktop = "plasma";

      overlays = [
        # nix-openclaw: supplies pkgs.openclaw (batteries-included gateway)
        inputs.nix-openclaw.overlays.default
      ];

      extraModules = [
        # Strictly for the fire-dragon browser
        inputs.chaotic.nixosModules.default
        inputs.nix-agent.nixosModules.default
        inputs.nur.modules.nixos.default
        inputs.home-manager.nixosModules.home-manager
        inputs.nix-flatpak.nixosModules.nix-flatpak
        inputs.ragenix.nixosModules.default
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
        # COSMIC night light — warms the screen through cosmic-comp's own DRM
        # master handle (works on tty1 where a SETGAMMA-based daemon gets
        # EACCES). Enabled in desktop-envs/cosmic/host.nix.
        inputs.cosmic-ext-nightlight.nixosModules.default
        # TODO: relocate into hosts/king/ — registry lists modules only
        {
          programs.globalprotect-openconnect.enable = true;
        }
      ];
    };
  };
in
  lib.mapAttrs (_: mkHost) hosts
