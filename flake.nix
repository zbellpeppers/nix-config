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

    # Strictly for the firedragon browser
    chaotic.url = "github:chaotic-cx/nyx/nyxpkgs-unstable";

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

    nix-agent.url = "github:JEFF7712/nix-agent";

    # ai-memory: long-term memory server for the box's agents (pi hooks +
    # routing skills).
    ai-memory.url = "github:akitaonrails/ai-memory";

    # openclaw: self-hosted AI assistant gateway (local mode, WebUI only —
    # no channels). nix-openclaw is its golden-path packaging (HM module +
    # pkgs overlay). Pinned to a release tag; bump the tag in the URL and
    # refresh with nix flake lock --update-input nix-openclaw.
    nix-openclaw = {
      url = "github:openclaw/nix-openclaw/v2026.12.8";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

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
    # flicker) — it works on COSMIC 1.12 where a SETGAMMA-based daemon hits
    # EACCES because the compositor holds master.
    # Pinned to a release tag. nixpkgs.follows: this repo is nixos-unstable, whose
    # Rust is new enough for libcosmic (upstream's no-follows warning was about
    # stable NixOS, where libcosmic needs a newer Rust than the release carries).
    cosmic-ext-nightlight = {
      url = "github:cosmic-nightlight/cosmic-ext-nightlight/v0.7.0";
      inputs.nixpkgs.follows = "nixpkgs";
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
