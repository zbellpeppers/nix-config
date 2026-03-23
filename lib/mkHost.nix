{
  nixpkgs,
  inputs,
  ...
}: {
  hostname,
  username,
  system ? "x86_64-linux",
  desktop ? null,
  modules ? [],
  overlays ? [],
}:
nixpkgs.lib.nixosSystem {
  inherit system;
  specialArgs = {inherit inputs;};
  modules =
    [
      # Specific host
      ../hosts/${hostname}
      # All systems
      ../system
      # External modules
      inputs.home-manager.nixosModules.home-manager
      inputs.nix-index-database.nixosModules.nix-index
      inputs.nix-flatpak.nixosModules.nix-flatpak
      inputs.ragenix.nixosModules.default
    ]
    ++ (nixpkgs.lib.optional (desktop != null) ../desktop-envs/${desktop})
    ++ [
      {
        nixpkgs = {
          config = {
            allowUnfree = true;
            # allowBroken = true; # Only turn on as needed
            # permittedInsecurePackages = ["qtwebengine-5.15.19"]; # Only turn on as needed
          };
          overlays = overlays;
        };
      }
      {
        home-manager.useGlobalPkgs = true;
        home-manager.useUserPackages = true;
        home-manager.backupFileExtension = "bak";
        home-manager.users.${username} = import ../home-manager/${hostname};
        home-manager.extraSpecialArgs = {inherit inputs;};
      }
    ]
    ++ modules;
}
