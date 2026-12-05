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
        8765 # for mnemosyne dashboard
        8504 # for pi-web dashboard
        9000
      ];
      extraInputRules = "ip saddr 192.168.5.40 tcp dport 22 accept";
    };
  };
}