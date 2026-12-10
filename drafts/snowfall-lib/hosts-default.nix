# snowfall-lib approach — hosts/default.nix  =>  REMOVED / REPLACED
#
# snowfall-lib has no mkHost factory and no hosts/ registry attrset. This file
# goes away. Its responsibilities are redistributed:
#
#   1. The `hosts = { king = { hostname, username, desktop, overlays,
#      extraModules }; }` registry  ->  one directory per machine under
#      systems/x86_64-linux/<name>/ (directory name = configuration name).
#
#   2. The mkHost factory's specialArgs (inputs, hostname, desktop, modules)
#      and the home-manager block (useGlobalPkgs, users.<name>.imports,
#      extraSpecialArgs, desktop-conditional desktop-envs imports)  ->  must be
#      re-expressed either in mkFlake's per-system config or as modules imported
#      by each system's default.nix. snowfall-lib does provide specialArgs/modules
#      knobs for systems, but the exact shape is UNVERIFIED — this is the risk
#      area of the snowfall route.
#
#   3. The `assert pathExists ../hosts/<hostname>` guard  ->  no direct
#      equivalent; snowfall resolves systems by directory presence. You'd lose
#      the "dir must be git-tracked" eval-time assert unless you re-add it in
#      lib/default.nix or a module.
#
# Future shape of what is today hosts/king/default.nix:
#
#   systems/x86_64-linux/king/default.nix
#   ------------------------------------
#   { config, lib, pkgs, ... }:
#   {
#     imports = [
#       # the old hosts/king/ subtree, relocated here (audio, boot, docker,
#       # environment, flatpak, fonts, gaming, hardware, network, nix,
#       # packages, printer, programs, secrets, security, services)
#     ];
#
#     # hostname, users, time, i18n, system.stateVersion stay as-is.
#     # desktop-envs/cosmic/host.nix + home-manager/king wiring move into
#     # the system's module list / mkFlake config instead of a factory.
#   }
#
# Net: more convention, less of your custom machinery. The factory's asserts,
# multi-user specialArgs, and desktop-conditional HM imports are the parts with
# no clean snowfall equivalent — they'd need bespoke re-implementation.