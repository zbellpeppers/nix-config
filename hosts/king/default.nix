{ pkgs, modules, ... }: {
  imports = [
    ./ai
    ./boot
    ./docker
    ./environment
    ./flatpak
    ./gaming
    ./hardware
    ./network
    ./packages
    ./programs
    ./secrets
    ./services
    modules.conf-to-nix
  ];

  environment.pathsToLink = [ "/share/zsh" ];

  networking.hostName = "king";

  users.users.zachary = {
    isNormalUser = true;
    description = "Zachary Bell Peppers";
    uid = 1000;
    shell = pkgs.bash;
    # Keep user services (openclaw-gateway) running 24/7, not just while logged in
    linger = true;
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
      "docker"
    ];
  };

  users.users.queen = {
    isNormalUser = true;
    description = "Queen";
    uid = 1001;
    shell = pkgs.bash;
    extraGroups = [ "networkmanager" ];
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIG044UXz+3J3Y9LIke65CLlxRQIcf1aITVykxZoG1kKJ"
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
      EDITOR = "hx";
      VISUAL = "hx";
    };
  };

  # Set helix to default sudoeditor
  security.sudo.extraConfig = ''
    Defaults editor=${pkgs.helix}/bin/hx
    Defaults pwfeedback
    queen ALL=(ALL) NOPASSWD: /run/current-system/sw/bin/shutdown
  '';

  # Uses local time
  time = {
    hardwareClockInLocalTime = true;
    timeZone = "America/New_York";
  };

  i18n.defaultLocale = "en_US.UTF-8";

  system.stateVersion = "26.05";
}
