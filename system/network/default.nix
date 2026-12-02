{ pkgs, ... }: {
  systemd.services."NetworkManager-wait-online" = {
    enable = true;
  };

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
      allowedTCPPorts = [ 9000 ];
    };
  };
}
