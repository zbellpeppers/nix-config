# flake-parts approach — flake.nix
#
# MINIMAL CHANGE: your mkHost factory + hosts/ registry survive untouched.
# flake.nix just wraps the existing outputs in mkFlake and adds the
# extraction surface (nixosModules / homeManagerModules / overlays / packages)
# alongside nixosConfigurations.
#
# Only real edits vs. today's flake.nix:
#   1. add the flake-parts input
#   2. wrap outputs in flake-parts.lib.mkFlake { inherit inputs; } { ... }
#   3. move nixosConfigurations under the `flake` attr; add extraction attrs
#   4. perSystem block for publishable packages (helix-trainer etc.)
{
  description = "Beppers personal flake";

  inputs = {
    flake-parts.url = "github:hercules-ci/flake-parts";

    # ---- all existing inputs unchanged (nixpkgs, home-manager,
    #      plasma-manager, nur, zed-extensions, nix-flatpak,
    #      nix-cachyos-kernel, ragenix, nixos-update-notifier,
    #      globalprotect-openconnect, shed) ----
  };

  outputs = inputs@{ flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [ "x86_64-linux" ];

      # Original flake attributes — the factory is imported exactly as today.
      flake = {
        nixosConfigurations =
          import ./hosts { inherit inputs; nixpkgs = inputs.nixpkgs; };

        # ---- extraction surface: what others consume via
        #      inputs.beppers.nixosModules.<name> etc. ----
        nixosModules = {
          # cosmic-desktop = import ./modules/nixos/cosmic-desktop;
        };
        homeManagerModules = {
          # zed-nixd = import ./modules/home/zed-nixd;
        };
        overlays.default = _final: _prev: { };
      };

      # Per-system outputs (publishable packages).
      perSystem = { pkgs, ... }: {
        packages = {
          # helix-trainer = pkgs.callPackage ../modules/helix-trainer { };
        };
      };

      # NOTE: still no `checks` output on purpose — this Nix fork's
      # derivationStrict fails checks embedding a toplevel drvPath. Use the
      # ~9s eval smoke test instead (see nix-config skill).
    };
}