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

    # Prebuilt weekly nix-index database for nix-locate. Local `nix-index`
    # DB builds fail on this box (the nix-env query step breaks when spawned
    # by the nix-index binary — coqPackages eval error not reproducible
    # standalone), so we use the prebuilt DB instead. No nixpkgs.follows:
    # keeping upstream's pin makes the DB derivation match their CI binary
    # cache.
    nix-index-database.url = "github:nix-community/nix-index-database";

    # ---- host tooling ----------------------------------------------------
    nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=latest";

    ragenix.url = "github:yaxitech/ragenix";

    # ai-memory: long-term memory server for the box's agents (pi hooks +
    # routing skills). Tracks upstream main (unpinned 2026-12); refresh with
    # nix flake lock --update-input ai-memory. No nixpkgs.follows — ai-memory
    # pins its own nixpkgs/rust toolchain for reproducible builds (same
    # reasoning as shed).
    ai-memory.url = "github:akitaonrails/ai-memory/main";

    # hermes-agent: NousResearch personal agent. HM module = user service + CLI.
    # Pinned to the latest stable release tag (docs: main can break the nix
    # packages at any time). No nixpkgs.follows: their uv2nix python pin is
    # tied to their pinned nixpkgs.
    hermes-agent.url = "github:NousResearch/hermes-agent/v1.0.0";
    # Revival 2026-12-10: the build-affecting subtree is pinned to the
    # last-known-good revs of the pre-retirement lock — upstream tracks
    # nixos-unstable + default branches, which drift out from under their
    # uv2nix python build (shed precedent). Their home-manager input is
    # checks-only upstream; left unpinned (never evaluated here).
    hermes-agent.inputs.nixpkgs.url = "github:NixOS/nixpkgs/02c087f3fe673c9e317f206a627cb6b910336dbe";
    hermes-agent.inputs.flake-parts.url = "github:hercules-ci/flake-parts/024633cd702b10285db5cb19b40ad48d2399ba60";
    hermes-agent.inputs.pyproject-nix.url = "github:pyproject-nix/pyproject.nix/ddc400a6883b042646d0940e65971bb7f7e96107";
    hermes-agent.inputs.uv2nix.url = "github:pyproject-nix/uv2nix/0fdaa03ea3c3c16dbb1fe4d69108f07227a4b42d";
    hermes-agent.inputs.pyproject-build-systems.url = "github:pyproject-nix/build-system-pkgs/a17819c85163988e063806ffc4f6d2716bc8ead8";

    # nix-agent: MCP server for NixOS/HM operations (build, diff, eval_config,
    # locate_option, check, generations) against this flake. Paired with
    # mcp-nixos (discovery vs operation). Pinned to a release tag.
    # No nixpkgs.follows — its dep fastmcp-slim is marked broken against
    # current nixpkgs (mcp >= 2); upstream's own pin (mcp 1.27.1) builds.
    # Low-trust install: no privilegedAutomation.
    nix-agent.url = "github:JEFF7712/nix-agent/v0.15.0";

    nixos-update-notifier = {
      url = "github:stuckj/nixos-update-notifier";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    globalprotect-openconnect = {
      url = "github:yuezk/GlobalProtect-openconnect";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # ---- desktop (COSMIC) ------------------------------------------------
    # cosmic-ext-nightlight: night-light applet that warms the screen by writing
    # gamma through cosmic-comp's own DRM master handle (no VT switch, no
    # flicker) — the working replacement for drm-colortemp on COSMIC 1.12, where
    # the daemon's SETGAMMA hits EACCES because the compositor holds master.
    # Pinned to a release tag. nixpkgs.follows: this repo is nixos-unstable, whose
    # Rust is new enough for libcosmic (upstream's no-follows warning was about
    # stable NixOS, where libcosmic needs a newer Rust than the release carries).
    cosmic-ext-nightlight = {
      url = "github:cosmic-nightlight/cosmic-ext-nightlight/v0.7.0";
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
