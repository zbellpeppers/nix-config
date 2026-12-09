{ pkgs, ... }: {
  # Networking / Ethernet / Wifi Configuration
  systemd.services."NetworkManager-wait-online".enable = true;

  networking = {
    networkmanager = {
      enable = true;
      plugins = with pkgs; [
        networkmanager-openvpn
      ];
    };

    nftables.enable = true;
    firewall = {
      enable = true;
      allowedTCPPorts = [
        8000 # for radiance engine
        8504 # for pi-web dashboard
      ];
      # SSH: only the wife's box. ai-memory 49374: whole LAN (her hermes and
      # other harnesses); access is gated by the ai-memory root bearer, not
      # this. openclaw 18789: whole LAN (OPNsense reverse proxy + direct);
      # gated by the gateway token, not this.
      extraInputRules = "ip saddr 192.168.5.40 tcp dport 22 accept\nip saddr 192.168.5.0/24 tcp dport 49374 accept\nip saddr 192.168.5.0/24 tcp dport 18789 accept";
    };
  };
}
