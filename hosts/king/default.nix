{ pkgs, modules, ... }: {
  imports = [
    ./ai
    ./audio
    ./boot
    ./docker
    ./environment
    ./flatpak
    ./fonts
    ./gaming
    ./hardware
    ./network
    ./nix
    ./packages
    ./printer
    ./programs
    ./secrets
    ./security
    ./services
    modules.conf-to-nix
  ];

  networking.hostName = "king";

  users.users.zachary = {
    isNormalUser = true;
    description = "Zachary Bell Peppers";
    uid = 1000;
    # linger keeps the user manager (user services — hermes gateway/backend,
    # detached daemons like the pi-web server) alive after logout.
    linger = true;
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

  # Agent scratch root (see AGENTS.md "Scratch"). systemd-tmpfiles-clean
  # (daily 08:20) deletes entries untouched for over 1d — the default file
  # age policy requires atime+btime+ctime+mtime all expired, so actively
  # used scratch survives and only abandoned scratch ages out.
  systemd.tmpfiles.rules = [
    "d /tmp/agents 0755 zachary users 1d"
  ];

  environment = {
    variables = {
      EDITOR = "hx";
      VISUAL = "zeditor";
    };
  };

  # Sudo: helix as editor, pwfeedback, queen's passwordless shutdown
  security.sudo.extraConfig = ''
    Defaults editor=${pkgs.helix}/bin/hx
    Defaults pwfeedback
    queen ALL=(ALL) NOPASSWD: /run/current-system/sw/bin/shutdown
  '';

  time = {
    hardwareClockInLocalTime = true;
    timeZone = "America/New_York";
  };

  i18n.defaultLocale = "en_US.UTF-8";

  system.stateVersion = "27.05";
}
