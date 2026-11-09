{ pkgs, ... }: {
  imports = [
    ./ai
    ./boot
    ./docker
    ./flatpak
    ./gaming
    ./hardware
    ./network
    ./nix
    ./packages
    ./programs
    ./services
  ];
  networking.hostName = "king";

  users.users.zachary = {
    isNormalUser = true;
    description = "Zachary Bell Peppers";
    shell = pkgs.bash;
    extraGroups = [
      "networkmanager"
      "wheel"
      "audio"
      "video"
      "nix"
      "lp"
      "scanner"
      "i2c"
      "ydotool"
      "render"
      "input"
      "uinput"
    ];
  };

  services = {
    # Set default keyboard layout
    xserver = {
      videoDrivers = [ "amdgpu" ];
      xkb = {
        layout = "us";
        variant = ",";
        options = "grp:win_space_toggle,caps:capslock";
      };
      autoRepeatDelay = 275;
      autoRepeatInterval = 32;
    };
  };

  environment = {
    # Set default terminal editor to helix
    variables = {
      EDITOR = "zeditor";
      VISUAL = "zeditor";
    };
  };

  # Set helix to default sudoeditor
  security.sudo.extraConfig = ''
    Defaults editor=${pkgs.zed-editor}/bin/zeditor
    Defaults pwfeedback
  '';

  # Uses local time
  time = {
    hardwareClockInLocalTime = true;
    timeZone = "America/New_York";
  };

  i18n = {
    defaultLocale = "en_US.UTF-8";
    extraLocaleSettings = {
      LC_ADDRESS = "en_US.UTF-8";
      LC_IDENTIFICATION = "en_US.UTF-8";
      LC_MEASUREMENT = "en_US.UTF-8";
      LC_MONETARY = "en_US.UTF-8";
      LC_NAME = "en_US.UTF-8";
      LC_NUMERIC = "en_US.UTF-8";
      LC_PAPER = "en_US.UTF-8";
      LC_TELEPHONE = "en_US.UTF-8";
      LC_TIME = "en_US.UTF-8";
    };
  };

  system.stateVersion = "26.05";
}
