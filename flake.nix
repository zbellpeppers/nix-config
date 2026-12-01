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

    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";

    hermes-agent.url = "github:NousResearch/hermes-agent/v0.23.5";

    # Lean upstream package + NixOS module: stamps a real version (upstream's
    # package reports 0.0.0, which makes requires_hermes plugins refuse to
    # load) and carries fixes. Provides nixosModules only, so the home-manager
    # module below still comes from inputs.hermes-agent.
    nix-hermes.url = "github:0xrsydn/nix-hermes-agent";

    zed-extensions = {
      url = "github:SwornSystems/nix-zed-extensions";
    };
  };

  outputs =
    { nixpkgs, ... }@inputs:
    {
      nixosConfigurations = import ./hosts { inherit inputs nixpkgs; };
    };
}
