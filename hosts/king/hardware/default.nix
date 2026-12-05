{
  config,
  lib,
  modulesPath,
  ...
}:
{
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
  boot.initrd.kernelModules = [ ];
  boot.kernelModules = [ ];
  boot.extraModulePackages = [ ];

  fileSystems."/" = {
    device = "/dev/disk/by-label/NIX-ROOT";
    fsType = "btrfs";
    options = [
      "subvol=@"
      "compress=lzo"
      "noatime"
    ];
  };

  fileSystems."/home" = {
    device = "/dev/disk/by-label/NIX-ROOT";
    fsType = "btrfs";
    options = [
      "subvol=@home"
      "compress=lzo"
      "noatime"
    ];
  };

  fileSystems."/nix" = {
    device = "/dev/disk/by-label/NIX-ROOT";
    fsType = "btrfs";
    options = [
      "subvol=@nix"
      "compress=lzo"
      "noatime"
    ];
  };

  fileSystems."/var" = {
    device = "/dev/disk/by-label/NIX-ROOT";
    fsType = "btrfs";
    options = [
      "subvol=@var"
      "compress=lzo"
      "noatime"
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
      "proto=tcp"
      "intr"
      "noatime"
      "rsize=1048576"
      "wsize=1048576"
      "bg"
      "_netdev"
    ];
  };

  services.btrfs.autoScrub = {
    enable = true;
    fileSystems = [
      "/"
      "/home"
      "/nix"
      "/var"
    ];
    interval = "weekly";
  };

  swapDevices = [ ];
  zramSwap = {
    enable = true;
    algorithm = "lz4";
  };

  networking.useDHCP = lib.mkDefault true;

  services.lact.enable = true;

  # LVFS firmware updates (SSD, dock, peripherals) via fwupdmgr.
  services.fwupd.enable = true;
  hardware = {
    cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
    amdgpu = {
      opencl.enable = true;
      overdrive.enable = true;
    };
    graphics = {
      enable = true;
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

    uinput.enable = true;
  };
}
