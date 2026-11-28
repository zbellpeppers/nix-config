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

    nix-openclaw = {
      url = "github:openclaw/nix-openclaw";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=latest";

    nur = {
      url = "github:nix-community/NUR";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    globalprotect-openconnect.url = "github:yuezk/GlobalProtect-openconnect";

    ragenix.url = "github:yaxitech/ragenix";

    nixos-update-notifier = {
      url = "github:stuckj/nixos-update-notifier";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    zed-extensions = {
      url = "github:SwornSystems/nix-zed-extensions";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { nixpkgs, ... }@inputs:
    {
      nixosConfigurations = import ./hosts { inherit inputs nixpkgs; };

      # Self-maintained packages (see modules/). Also built via the system
      # config; exposed here for standalone building/updating:
      #   nix build .#packages.x86_64-linux.pi-web
      # (@agegr/pi-web — mainline pi-web, https://github.com/agegr/pi-web)
      #   nix build .#packages.x86_64-linux.zed-xonsh
      # (local Zed extension, tree-sitter xonsh grammar compiled to wasm via
      # nix-zed-extensions; needs pkgs with the zed-extensions overlay, which
      # the zed-extensions flake's legacyPackages deliberately does not carry)
      packages.x86_64-linux = {
        pi-web = nixpkgs.legacyPackages.x86_64-linux.callPackage ./modules/pi-web/pi-web.nix { };
        zed-xonsh =
          (import nixpkgs {
            system = "x86_64-linux";
            overlays = [ inputs.zed-extensions.overlays.default ];
          }).callPackage
            ./modules/zed-xonsh/zed-xonsh.nix
            { };
        xonsh-lsp = nixpkgs.legacyPackages.x86_64-linux.callPackage ./modules/xonsh-lsp/xonsh-lsp.nix { };
      };
    };
}
