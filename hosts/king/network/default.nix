{ ... }: {
  # Networking / Ethernet / Wifi Configuration
  networking = {
    firewall = {
      allowedTCPPorts = [
        8000 # for radiance engine
      ];
      extraInputRules = "ip saddr 192.168.5.40 tcp dport 22 accept";
    };
  };
}
