{ lib, pkgs, ... }:
{
  services = {
    # Kill the largest process before the kernel OOM-kills the desktop
    # session — vLLM model loads can spike past RAM+zram headroom.
    earlyoom.enable = true;

    # Interactive per-app firewall (complements networking.firewall).
    opensnitch.enable = true;

    keyd = {
      enable = true;
      keyboards = {
        default = {
          ids = [ "*" ];
          settings = {
            main = {
              space = "macro2(0, 0, space)";
            };
          };
        };
      };
    };
  };

  environment.systemPackages = with pkgs; [
    opensnitch-ui # tray UI for the opensnitch daemon above
  ];

  # Prevent keyd from starting on boot
  systemd.services.keyd.wantedBy = lib.mkForce [ ];
}
