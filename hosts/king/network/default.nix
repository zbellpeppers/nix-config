{ ... }: {
  # Networking / Ethernet / Wifi Configuration
  networking = {
    firewall = {
      allowedTCPPorts = [ 3000 ];
      extraInputRules = "tcp dport 22 ip saddr 192.168.5.40 accept";
    };
  };
}
