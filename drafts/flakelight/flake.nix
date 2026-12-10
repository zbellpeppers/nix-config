# flakelight approach — flake.nix
#
# MINIMAL CHANGE, like flake-parts: your mkHost factory + hosts/ registry
# survive untouched. flakelight's `nixosConfigurations` accepts a pre-built
# nixpkgs.lib.nixosSystem *result*, so `import ./hosts { ... }` (which is
# lib.mapAttrs over your registry) passes straight through. Your existing
# overlay + nixpkgsPolicy wiring in the registry stays in charge; flakelight's
# propagationModule (which would forward ITS overlays/nixpkgs config) is not
# needed and not used here.
#
# First-class module exposure (verified from API_GUIDE): flakelight provides
# `nixosModules` / `homeModules` (plural, AttrOf Module) as blessed options —
# not just the generic `outputs` hatch. Path form is preferred for debug output.
{
  description = "Beppers personal flake";

  inputs = {
    flakelight.url = "github:nix-community/flakelight";
    # Standard (optional): flakelight carries its own nixpkgs input; following
    # avoids a double nixpkgs eval. Safe — unlike nix-cachyos-kernel, upstream
    # does not forbid follows.
    flakelight.inputs.nixpkgs.follows = "nixpkgs";

    # ---- all existing inputs unchanged (nixpkgs, home-manager,
    #      plasma-manager, nur, zed-extensions, nix-flatpak,
    #      nix-cachyos-kernel [NO follows], ragenix,
    #      nixos-update-notifier, globalprotect-openconnect,
    #      shed [pinned nixpkgs]) ----
  };

  outputs = inputs@{ flakelight, ... }:
    flakelight ./. {
      # Existing host config — factory + registry verbatim (see hosts-default.nix).
      nixosConfigurations =
        import ./hosts { inherit inputs; nixpkgs = inputs.nixpkgs; };

      # ---- extraction surface: first-class, path form preferred ----
      nixosModules = {
        # cosmic-desktop = ./modules/nixos/cosmic-desktop;
      };
      homeModules = {
        # zed-nixd = ./modules/home/zed-nixd;
        # NOTE: flakelight names it `homeModules`, not `homeManagerModules`.
      };

      # Optional first-class outputs (simpler than flake-parts' perSystem):
      #   overlays.default = final: prev: { };
      #   devShell = pkgs: { packages = [ pkgs.nil ]; };
      #   packages.<name> = ...;   # exact shape per flakelight packages option
      # (left as comments until you pick an extraction target.)

      # NOTE: still no `checks` output on purpose — this Nix fork's
      # derivationStrict fails checks embedding a toplevel drvPath. flakelight
      # does not auto-add checks, so the no-flake-check rule is preserved.
    };
}