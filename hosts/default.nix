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
                    ++ lib.optional (desktop != null) ../desktop-envs/${desktop}/home;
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
      desktop = "oxwm"; # draft iteration — oxwm stays in tree; not yet activated

      overlays = [
        (import ../overlays/fastmcp.nix)
        inputs.nix-cachyos-kernel.overlays.pinned
      ];

      extraModules = [
        inputs.nix-agent.nixosModules.default
        inputs.home-manager.nixosModules.home-manager
        inputs.ragenix.nixosModules.default
        inputs.ai-memory.nixosModules.default
        {
          environment.systemPackages = [
            inputs.ragenix.packages.x86_64-linux.default
          ];
        }
        inputs.globalprotect-openconnect.nixosModules.default
        {
          programs.globalprotect-openconnect = {
            enable = true;
            # The module's default builds from the host's pkgs (nettle
            # 4.0: libhogweed.so.6 -> .7 breaks auto-patchelf on the
            # prebuilt binaries). Use the input's own package, built
            # against its pinned nixpkgs (flake.nix).
            package = inputs.globalprotect-openconnect.packages.x86_64-linux.default;
          };
        }
      ];
    };
  };
in
  lib.mapAttrs (_: mkHost) hosts
