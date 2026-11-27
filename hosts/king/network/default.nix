{ ... }: {
  # Networking / Ethernet / Wifi Configuration
  networking = {
    firewall = {
      allowedTCPPorts = [
        3000
        8504 # For pi-web
      ];
      extraInputRules = "ip saddr 192.168.5.40 tcp dport 22 accept";
    };
  };
}
