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

    zen-browser = {
      url = "github:youwen5/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    ragenix.url = "github:yaxitech/ragenix";

    nix-agent.url = "github:JEFF7712/nix-agent";

    # ai-memory: long-term memory server for the box's agents (pi hooks +
    # routing skills).
    ai-memory.url = "github:akitaonrails/ai-memory/v3.8.5";

    # Hermes Agent (Nous Research) — Home Manager module only; pinned to a
    # release tag, version label overridden in home-manager/king/hermes.
    # No nixpkgs.follows: its pm-packages patch only applies to patchelf
    # 0.19.2 (its locked nixpkgs); this repo's nixpkgs has 0.15.2.
    hermes-agent.url = "github:NousResearch/hermes-agent/v1.1.1";

    # Pinned nixpkgs (not follows): the prebuilt binaries link
    # libhogweed.so.6, renamed to .7 in nettle 4.0. Pin = this input's
    # own flake.lock rev (1e69be93); verified standalone build.
    globalprotect-openconnect = {
      url = "github:yuezk/GlobalProtect-openconnect";
      inputs.nixpkgs.url = "github:NixOS/nixpkgs/1e69be93f90631933f1b6cb823bc985c152d2575";
    };

    # ---- desktop (oxwm) ---------------------------------------------------
    # Track upstream tags directly instead of waiting on nixpkgs
    # (v0.14.0 vs nixpkgs v0.13.0). Package only: the windowManager
    # module stays nixpkgs'. Bump = change the tag + regenerate
    # desktop-envs/oxwm/patches/xcursor-theme.patch against the new src.
    oxwm = {
      url = "github:tonybanters/oxwm/v0.14.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # ---- kernels (cachyos) ---------------------------------------------------
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";
  };

  outputs = inputs @ {flakelight, ...}:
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
