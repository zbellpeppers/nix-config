# snowfall-lib approach — flake.nix
#
# BIGGER CHANGE: snowfall-lib expects a fixed directory tree and replaces your
# outputs wholesale. There is no `flake = { ... }` escape hatch for arbitrary
# attrs — everything routes through its conventions:
#
#   systems/<arch>-<format>/<system-name>/default.nix   (was hosts/<hostname>/)
#   homes/<arch>-<format>/<home-name>/default.nix       (was home-manager/<hostname>/)
#   packages/<name>/default.nix                         (was modules/<name>/ self-maintained pkgs)
#   modules/nixos/<name>/ + modules/home/<name>/        (extracted modules)
#   overlays/<name>/default.nix
#   lib/default.nix                                     (custom lib helpers)
#
# Your mkHost factory + hosts/ registry have no direct equivalent — each machine
# becomes a directory under systems/, and the specialArgs/HM wiring the factory
# injected must be re-expressed via mkFlake's per-system config (exact knobs
# below are a SKETCH — verify against snowfall-lib docs before adopting).
{
  description = "Beppers personal flake";

  inputs = {
    snowfall-lib = {
      url = "github:snowfallorg/lib";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # ---- all existing inputs unchanged ----
  };

  outputs = inputs:
    inputs.snowfall-lib.mkFlake {
      inherit inputs;
      src = ./.;

      # Default exports consumers can rely on (names resolve to dirs under
      # packages/, overlays/, modules/ once the tree is restructured).
      alias = {
        packages.default = "helix-trainer";
        overlays.default = "beppers";
        modules.nixos.default = "cosmic-desktop";
        modules.home.default = "zed-nixd";
      };

      # SKETCH — specialArgs (inputs, hostname, desktop, modules) and the
      # home-manager wiring that mkHost used to inject are configured here
      # or per-system, NOT by a factory. Verify exact attribute names.
      # systems.x86_64-linux.king = { ... };  # <- unverified shape
    };

    # NOTE: still avoid `nix flake check` on this box (derivationStrict
    # pitfall). snowfall-lib may want to emit checks — disable or ignore.
}