{ pkgs, ... }: {
  services = {
    flatpak.enable = true;
    # Packages that require higher permissions access
    udev.packages = with pkgs; [
      via
    ];

    # Openssh configuration
    openssh = {
      enable = true;
      ports = [ 22 ];
      openFirewall = false; # Firewall access is managed explicitly so SSH can be restricted by source IP
      settings = {
        PasswordAuthentication = true;
        AllowUsers = [ "queen" ]; # Allows all users by default. Can be [ "user1" "user2" ]
        UseDns = true;
        X11Forwarding = false;
        PermitRootLogin = "prohibit-password"; # "yes", "without-password", "prohibit-password", "forced-commands-only", "no"
      };
    };

    irqbalance = {
      enable = true;
    };
  };
}
