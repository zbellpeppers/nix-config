# flake-parts approach — hosts/default.nix
#
# UNCHANGED. Under flake-parts this file stays exactly as it is today:
# the `mkHost` factory, the `nixpkgsPolicy` module, the assert-on-tracked-dir
# check, the multi-user specialArgs (inputs/hostname/desktop/modules), and the
# `hosts = { king = { ... }; }` registry all survive verbatim.
#
# The only thing that changes is how flake.nix consumes it — instead of
#   outputs = { nixpkgs, ... }@inputs: { nixosConfigurations = hosts; }
# you write
#   outputs = inputs@{ flake-parts, ... }:
#     flake-parts.lib.mkFlake { inherit inputs; } {
#       flake.nixosConfigurations = import ./hosts { inherit inputs; nixpkgs = inputs.nixpkgs; };
#       ...
#     }
#
# Optional later addition (not needed for v1): if you want the host registry
# itself to expose per-host modules, add a `nixosModules` attrset here — but
# for sharing reusable modules, extract them under modules/nixos/ and wire
# them in flake.nix's `flake.nixosModules` instead.
#
# => No edits to this file required. That is the selling point of the
#    flake-parts route for this repo.