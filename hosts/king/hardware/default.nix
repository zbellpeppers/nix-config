{
  config,
  lib,
  modulesPath,
  pkgs,
  ...
}: {
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
  ];

  boot.initrd.availableKernelModules = [
    "nvme"
    "xhci_pci"
    "ahci"
    "thunderbolt"
    "usbhid"
    "sd_mod"
  ];
  boot.initrd.kernelModules = ["amdgpu"];
  boot.kernelModules = [];
  boot.extraModulePackages = [];

  fileSystems."/" = {
    device = "/dev/disk/by-label/NIX-ROOT";
    fsType = "btrfs";
    options = [
      "subvol=@"
      "compress=lzo"
      "noatime"
      "space_cache=v2"
      "discard=async"
    ];
  };

  fileSystems."/home" = {
    device = "/dev/disk/by-label/NIX-ROOT";
    fsType = "btrfs";
    options = [
      "subvol=@home"
      "compress=lzo"
      "noatime"
      "space_cache=v2"
      "discard=async"
    ];
  };

  fileSystems."/nix" = {
    device = "/dev/disk/by-label/NIX-ROOT";
    fsType = "btrfs";
    options = [
      "subvol=@nix"
      "compress=lzo"
      "noatime"
      "space_cache=v2"
      "discard=async"
    ];
  };

  fileSystems."/var" = {
    device = "/dev/disk/by-label/NIX-ROOT";
    fsType = "btrfs";
    options = [
      "subvol=@var"
      "compress=lzo"
      "noatime"
      "space_cache=v2"
      "discard=async"
    ];
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-label/NIX-BOOT";
    fsType = "vfat";
    options = [
      "fmask=0022"
      "dmask=0022"
    ];
  };

  fileSystems."/mnt/nfs" = {
    device = "truenas:/mnt/main_8tb_redundant/nfs";
    fsType = "nfs";
    options = [
      "soft"
      "x-systemd.automount"
      "x-systemd.idle-timeout=5min"
      "x-systemd.device-timeout=5s"
      "x-systemd.mount-timeout=10s"
      "_netdev"
    ];
  };

  # Enable btrfs autoscrubbing
  services.btrfs.autoScrub = {
    enable = true;
    fileSystems = [
      "/"
      "/home"
      "/nix"
      "/var"
      "/tmp"
    ];
    interval = "weekly";
  };

  # Enable zram swap
  swapDevices = [];
  zramSwap = {
    enable = true;
    algorithm = "lzo";
  };

  # Enables DHCP on each ethernet and wireless interface. In case of scripted networking
  # (the default) this is the recommended approach. When using systemd-networkd it's
  # still possible to use this option, but it's recommended to use it in conjunction
  # with explicit per-interface declarations with `networking.interfaces.<interface>.useDHCP`.
  networking.useDHCP = lib.mkDefault true;
  # networking.interfaces.enp12s0u5.useDHCP = lib.mkDefault true;

  # Hardware config
  hardware = {
    cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
    amdgpu = {
      opencl.enable = true;
    };
    graphics = {
      enable = true;
      enable32Bit = true;
      extraPackages = with pkgs; [
        rocmPackages.clr.icd
      ];
    };

    # Required for usevia.app
    keyboard.qmk.enable = true;

    # Monitor brightness
    i2c.enable = true;

    bluetooth = {
      enable = true;
      powerOnBoot = true;
      settings = {
        General = {
          Experimental = true;
        };
      };
    };
  };
}
