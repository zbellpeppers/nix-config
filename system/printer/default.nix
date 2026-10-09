{ pkgs, ... }: {
  # Needed drivers for canon laser printer
  services.printing = {
    enable = true;
    drivers = [
      pkgs.canon-cups-ufr2
      pkgs.cups-filters
      pkgs.cups-browsed
    ];
  };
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
