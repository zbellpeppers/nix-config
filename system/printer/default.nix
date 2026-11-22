{ pkgs, ... }: {
  # Needed drivers for canon laser printer
  # (cups-filters and cups-browsed are added by the NixOS module already)
  services.printing = {
    enable = true;
    drivers = [ pkgs.canon-cups-ufr2 ];
    # Auto-discovery of network printers (on by default when avahi is enabled)
    browsed.enable = true;
  };

  # DE-agnostic printer GUI (COSMIC has no built-in print panel);
  # the CUPS web UI at http://localhost:631 works too
  programs.system-config-printer.enable = true;
  # Network discovery
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };
  hardware.sane = {
    enable = true;
    openFirewall = true;
    extraBackends = [
      pkgs.sane-airscan
    ];
  };
  services.saned = {
    enable = true;
    extraConfig = "192.168.5.9";
  };
}
