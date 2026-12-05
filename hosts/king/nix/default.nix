{ pkgs, ... }:
{
  # Store hygiene: dedupe identical paths across toolchains/fleets, and
  # garbage-collect weekly with a 30-day window so in-progress builds and
  # recent generations stay safe.
  nix = {
    settings.auto-optimise-store = true;
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };
  };

  environment.systemPackages = with pkgs; [
    nix-output-monitor # readable build progress (nom)
  ];
}