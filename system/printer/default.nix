{
  pkgs,
  ...
}:
{
  # Needed drivers for canon laser printer
  services.printing = {
    enable = true;
    drivers = [
      pkgs.canon-cups-ufr2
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
  };
  services.saned = {
    enable = true;
    extraConfig = "192.168.5.225";
  };
}
