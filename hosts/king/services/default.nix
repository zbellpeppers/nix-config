{
  lib,
  pkgs,
  ...
}: {
  imports = [
    ./restic.nix
    ./anki-sync.nix
    ./kanata.nix
  ];

  services = {
    # Kill the largest process before the kernel OOM-kills the desktop
    # session — vLLM model loads can spike past RAM+zram headroom.
    earlyoom.enable = true;

    # Interactive per-app firewall (complements networking.firewall).
    opensnitch = {
      enable = true;
      # ebpf build fails on linuxPackages_latest (7.4): LLVM 23 `llc`
      # DataLayout crash against the new kernel headers. Userspace /proc
      # monitoring keeps the daemon + UI working; revisit when nixpkgs
      # carries an opensnitch-ebpf fix for 7.4.
      settings.ProcMonitorMethod = "proc";
    };

    flatpak.enable = true;

    # Packages that require higher permissions access
    udev.packages = with pkgs; [
      via
    ];

    openssh = {
      enable = true;
      ports = [22];
      openFirewall = false; # Firewall access is managed explicitly so SSH can be restricted by source IP
      settings = {
        PasswordAuthentication = true;
        AllowUsers = ["queen"];
        UseDns = true;
        X11Forwarding = false;
        PermitRootLogin = "prohibit-password";
      };
    };

    irqbalance = {
      enable = true;
    };

    keyd = {
      enable = true;
      keyboards = {
        default = {
          ids = ["*"];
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
  systemd.services.keyd.wantedBy = lib.mkForce [];
}
