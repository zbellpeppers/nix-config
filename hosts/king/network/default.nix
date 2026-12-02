{ ... }: {
  # Networking / Ethernet / Wifi Configuration
  networking = {
    firewall = {
      allowedTCPPorts = [
        8000 # for radiance engine
        8765 # for mnemosyne dashboard
      ];
      extraInputRules = "ip saddr 192.168.5.40 tcp dport 22 accept";
    };
  };
}
