{ ... }: {
  programs.starship.enableIonIntegration = true;
  home.shell.enableIonIntegration = true;
  xdg.configFile = {
    "ion/default.ion".text = builtins.readFile ./default.ion;
  };
  programs.ion = {
    enable = true;
    initExtra = "source /home/zachary/.config/ion/default.ion";
    shellAliases = {
      wget = "wget -c";
      grep = "grep --color=auto";
      fgrep = "fgrep --color=auto";
      egrep = "egrep --color=auto";
      hw = "lshw -short";
      ports = "ss -tulanp";
      reboot = "systemctl reboot";
      shutdown = "systemctl shutdown";
      poweroff = "systemctl poweroff";
      halt = "systemctl halt";
      # Systemd
      scstat = "sudo systemctl status";
      scstart = "sudo systemctl start";
      scstop = "sudo systemctl stop";
      screstart = "sudo systemctl restart";
      scenable = "sudo systemctl enable";
      scdisable = "sudo systemctl disable";
      screload = "sudo systemctl reload";
      scdreload = "sudo systemctl daemon-reload";
      # Systemd User
      uscstat = "systemctl --user status";
      uscstart = "systemctl --user start";
      uscstop = "systemctl --user stop";
      uscrestart = "systemctl --user restart";
      uscenable = "systemctl --user enable";
      uscdisable = "systemctl --user disable";
      uscreload = "systemctl --user reload";
      uscdreload = "systemctl --user daemon-reload";
      # Mounting
      mountall = "sudo mount -av";
      remountnfs = "sudo umount /mnt/nfs && sudo mount -av";
      # Docker
      ldock = "lazydocker";
      dockcdown = "docker compose stop && docker compose down";
      dockcup = "docker compose up -d";
      dockcrestart = "docker compose restart";
      dockupdate = "docker compose stop && docker compose pull && docker compose up -d";
      # Ls (requires eza)
      ls = "eza -al --color=always --group-directories-first --icons=always";
      la = "eza -a --color=always --group-directories-first --icons=always";
      ll = "eza -l --color=always --group-directories-first --icons=always";
      lt = "eza -aT --color=always --group-directories-first --icons=always";
      # Nixos
      nrt = "/home/zachary/nix-config/rebuild.xsh test";
      nrs = "/home/zachary/nix-config/rebuild.xsh switch";
      nrb = "/home/zachary/nix-config/rebuild.xsh boot";
      nrbd = "/home/zachary/nix-config/rebuild.xsh dry-build";
      nrba = "/home/zachary/nix-config/rebuild.xsh dry-activate";
      nrbr = "/home/zachary/nix-config/rebuild.xsh dry-run";
      upflake = "cd /home/zachary/nix-config && nix flake update";
      upplasma = "/home/zachary/nix-config/plasma-update.xsh";
    };
  };
}
