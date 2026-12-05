# flakelight approach — hosts/default.nix
#
# UNCHANGED — same outcome as the flake-parts route. flakelight imposes no
# directory tree and does not replace your mkHost factory or hosts/ registry.
#
# Why it survives: flakelight's `nixosConfigurations` option accepts each value
# as EITHER a set of nixpkgs.lib.nixosSystem args, OR the *result* of calling
# nixpkgs.lib.nixosSystem, OR a function returning either. Your factory
# (`lib.mapAttrs (_: mkHost) hosts`) produces nixosSystem RESULTS, so flake.nix
# can pass `import ./hosts { ... }` straight into `nixosConfigurations` with no
# restructuring of this file.
#
# propagationModule subtlety (why you DON'T need it):
#   - When you pass nixosSystem ARGS (not results), flakelight wraps them in an
#     internal `mkNixos` that PREPENDS `config.propagationModule` to modules.
#     propagationModule forwards flakelight's OWN withOverlays / packageOverlay /
#     nixpkgs.config and injects a `flake` module arg (inputs', outputs').
#   - You do NOT use flakelight's overlay/nixpkgs management — your registry
#     already wires overlays (zed-extensions, shed, cachyos pinned) and the
#     nixpkgsPolicy module (allowUnfree, permittedInsecurePackages). So you pass
#     bare factory RESULTS, mkNixos wrapping does not apply, and
#     propagationModule is irrelevant.
#   - If you ever wanted flakelight to own overlays centrally, that'd be a
#     larger restructure (pass args + use propagationModule + drop your registry
#     overlay list). Not recommended — your current wiring works and is explicit.
#
# What this means concretely:
#   - mkHost factory:           verbatim
#   - hosts/ registry (king):   verbatim (overlays, extraModules, desktop)
#   - assert-on-tracked-dir:    verbatim (still fires at eval)
#   - multi-user specialArgs:   verbatim (inputs/hostname/desktop/modules)
#   - home-manager wiring:      verbatim (useGlobalPkgs, users.zachary/queen,
#                               desktop-conditional desktop-envs imports)
#
# => No edits to this file required. The only file that changes is flake.nix.