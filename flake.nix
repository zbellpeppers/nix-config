{
  description = "Beppers personal flake";

  inputs = {
    # ---- base ----------------------------------------------------------
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # flakelight: nix-community's lightweight flake framework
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
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Prebuilt weekly nix-index database for nix-locate. Local `nix-index`
    # DB builds fail on this box (the nix-env query step breaks when spawned
    # by the nix-index binary — coqPackages eval error not reproducible
    # standalone), so we use the prebuilt DB instead. No nixpkgs.follows:
    # keeping upstream's pin makes the DB derivation match their CI binary
    # cache (same reasoning as nix-cachyos-kernel).
    nix-index-database.url = "github:nix-community/nix-index-database";

    # ---- host tooling ----------------------------------------------------
    nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=latest";

    # CachyOS kernel: Zen4-tuned variants with binary cache on the release
    # branch. No nixpkgs.follows — upstream requires its own nixpkgs pin
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";

    ragenix.url = "github:yaxitech/ragenix";

    hermes-agent.url = "github:NousResearch/hermes-agent/v0.23.6";

  # ai-memory: long-term memory server for hermes (lifecycle hooks + MCP).
  # No nixpkgs.follows — ai-memory pins its own nixpkgs/rust toolchain for
  # reproducible builds (same reasoning as hermes-agent and shed above).
  ai-memory.url = "github:akitaonrails/ai-memory/v3.7.3";

    nixos-update-notifier = {
      url = "github:stuckj/nixos-update-notifier";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    globalprotect-openconnect = {
      url = "github:yuezk/GlobalProtect-openconnect";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # ---- shells ----------------------------------------------------------
    # shed: POSIX shell with modal (vim/emacs) line editor, SQLite history,
    # autocmds.
    shed = {
      url = "github:km-clay/shed";
      inputs.nixpkgs.url = "github:nixos/nixpkgs/d233902339c02a9c334e7e593de68855ad26c4cb";
    };
  };

  outputs =
    inputs@{ flakelight, ... }:
    flakelight ./. {
      # factory + registry unchanged — flakelight passes the results through
      nixosConfigurations = import ./hosts {
        inherit inputs;
        nixpkgs = inputs.nixpkgs;
      };

      # extraction surface — fill in when publishing modules
      # nixosModules = { cosmic-desktop = ./modules/nixos/cosmic-desktop; };
      # homeModules = { zed-nixd = ./modules/home/zed-nixd; };

      # No checks output (derivationStrict fails on embedded drvPaths).
      # Smoke test: nix eval --raw .#nixosConfigurations.king.config.system.build.toplevel.drvPath
      # Never `nix flake check` — queues unrelated build closures.
    };
}
