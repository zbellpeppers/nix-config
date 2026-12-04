{
  description = "Beppers personal flake";

  inputs = {
    # ---- base ----------------------------------------------------------
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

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
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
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

    ragenix.url = "github:yaxitech/ragenix";

    nixos-update-notifier = {
      url = "github:stuckj/nixos-update-notifier";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    globalprotect-openconnect = {
      url = "github:yuezk/GlobalProtect-openconnect";
      inputs.nixpkgs.follows = "nixpkgs"; # NEW
    };

    # ---- kernel ----------------------------------------------------------
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";
  };

  outputs =
    { nixpkgs, ... }@inputs:
    let
      hosts = import ./hosts { inherit inputs nixpkgs; };
    in
    {
      nixosConfigurations = hosts;

      # Evaluation-only smoke test: `nix flake check` fails on any module
      # error (bad option, missing import, type clash) without building.
      checks.x86_64-linux.eval =
        let
          drvPaths = nixpkgs.lib.concatStringsSep "\n" (
            nixpkgs.lib.attrValues (
              nixpkgs.lib.mapAttrs (_: cfg: cfg.config.system.build.toplevel.drvPath) hosts
            )
          );
        in
        nixpkgs.runCommandNoCC "nixos-eval-check" { } ''
          echo "${drvPaths}" > $out
        '';
    };
}
