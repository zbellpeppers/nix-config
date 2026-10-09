{ ... }: {
  # Networking / Ethernet / Wifi Configuration
  networking = {
    firewall = {
      allowedTCPPorts = [ 3000 ];
    };
  };
}
