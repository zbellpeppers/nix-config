{
  description = "Beppers personal flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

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

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=latest";

    nur = {
      url = "github:nix-community/NUR";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    globalprotect-openconnect.url = "github:yuezk/GlobalProtect-openconnect";

    ragenix.url = "github:yaxitech/ragenix";

    cosmic-nightlight.url = "github:cosmic-nightlight/cosmic-nightlight/v0.6.1";
  };

  outputs =
    { nixpkgs, ... }@inputs:
    {
      nixosConfigurations = import ./hosts { inherit inputs nixpkgs; };
      packages.x86_64-linux."json-to-nix" = import ./modules/json-to-nix/package.nix {
        pkgs = nixpkgs.legacyPackages.x86_64-linux;
      };
      packages.x86_64-linux."toml-to-nix" = import ./modules/toml-to-nix/package.nix {
        pkgs = nixpkgs.legacyPackages.x86_64-linux;
      };
    };
}
