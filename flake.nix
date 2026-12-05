{
  description = "Beppers personal flake";

  inputs = {
    # ---- base ----------------------------------------------------------
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # flakelight: nix-community's lightweight flake framework (simplicity-first
    # alternative to flake-parts). Follows nixpkgs — unlike nix-cachyos-kernel,
    # upstream does not require its own nixpkgs pin.
    flakelight = {
      url = "github:nix-community/flakelight";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # ---- home-manager stack ---------------------------------------------
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    nur = {
      url = "github:nix-community/NUR";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    zed-extensions = {
      url = "github:SwornSystems/nix-zed-extensions";
      inputs.nixpkgs.follows = "nixpkgs"; # NEW
    };

    # ---- host tooling ----------------------------------------------------
    nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=latest";

    # CachyOS kernel: Zen4-tuned variants with binary cache on the release
    # branch. NOTE: no nixpkgs.follows — upstream requires its own nixpkgs
    # pin so CachyOS patches match the kernel version (and cache hits).
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";

    ragenix.url = "github:yaxitech/ragenix";

    nixos-update-notifier = {
      url = "github:stuckj/nixos-update-notifier";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    globalprotect-openconnect = {
      url = "github:yuezk/GlobalProtect-openconnect";
      inputs.nixpkgs.follows = "nixpkgs"; # NEW
    };

    # ---- shells ----------------------------------------------------------
    # shed: POSIX shell with modal (vim/emacs) line editor, SQLite history,
    # autocmds. Shell for all repo scripting and both users' login shells.
    # NOTE: nixpkgs deliberately pinned to d2339023 (shed repo's own lock
    # rev), NOT following ours: shed's rusqlite "bundled" sqlite fails to
    # link against current nixpkgs's toolchain (rust-lld: unable to find
    # -lsqlite3). Nix ignores dependency flake.locks, so the pin is explicit.
    # Revisit when either side updates past the breakage.
    shed = {
      url = "github:km-clay/shed";
      inputs.nixpkgs.url = "github:nixos/nixpkgs/d233902339c02a9c334e7e593de68855ad26c4cb";
    };
  };

  outputs =
    inputs@{ flakelight, ... }:
    flakelight ./. {
      # Existing host config — mkHost factory + registry stay verbatim.
      # flakelight accepts nixosSystem RESULTS directly, so our own overlay
      # and nixpkgsPolicy wiring in the registry remains authoritative
      # (flakelight's propagationModule is not used).
      nixosConfigurations =
        import ./hosts { inherit inputs; nixpkgs = inputs.nixpkgs; };

      # ---- extraction surface (flakelight first-class options) ----
      # nixosModules = { cosmic-desktop = ./modules/nixos/cosmic-desktop; };
      # homeModules = { zed-nixd = ./modules/home/zed-nixd; };

      # Fast eval smoke test (no flake `checks` output on purpose): this Nix
      # fork's derivationStrict validates embedded store paths, so any check
      # that embeds a toplevel drvPath fails whenever the config is newer than
      # the last build. Use instead (~9 s, pure eval, catches syntax/import/
      # option-name/type errors; not build failures):
      #   nix eval --raw .#nixosConfigurations.king.config.system.build.toplevel.drvPath
      # Never plain `nix flake check` here: its build phase queues closures
      # (observed 67 GiB fetch plan).
    };
}
