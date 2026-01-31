{...}: {
  systemd.services."NetworkManager-wait-online" = {
    enable = true;
  };

  # Networking / Ethernet / Wifi Configuration
  networking = {
    networkmanager = {
      enable = true;
    };

    # Enable NfTables - Updated Firewall
    nftables.enable = true;
    firewall = {
      enable = true;
      allowedTCPPorts = [9000];
    };
  };
}
