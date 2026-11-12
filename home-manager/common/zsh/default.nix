{ ... }: {
  programs.zsh = {
    enable = true;

    autosuggestion = {
      enable = true;
      strategy = [
        "history"
        "completion"
      ];
    };

    history = {
      append = true;
      expireDuplicatesFirst = true;
      ignoreAllDups = true;
      ignoreSpace = true;
      save = 25000;
      size = 25000;
    };

    historySubstringSearch = {
      enable = true;
    };

    fastSyntaxHighlighting = {
      enable = true;
    };

    antidote = {
      enable = true;
      plugins = [
        "none9632/zsh-sudo"
        "MichaelAquilina/zsh-you-should-use"
        "ajeetdsouza/zoxide"
      ];
    };

    # --- Migrated from xonsh (rc.xsh / aliases.xsh) ---
    # All of the following are ADDITIVE home-manager options. They are merged
    # into the generated .zshrc/.zshenv and do NOT replace the file, so the
    # zellij & starship enableZshIntegration hooks stay intact.

    # zsh completion (xonsh had tab completion enabled)
    enableCompletion = true;

    # $AUTO_CD = True
    autocd = true;

    # Environment (from the "Enviorment" section of rc.xsh)
    envExtra = ''
      export EDITOR="zeditor"
      export VISUAL="zeditor"
      export DOCKER_HOST="unix://$XDG_RUNTIME_DIR/docker.sock"
      export PATH="/home/zachary/.local/bin:/home/zachary/go/bin:/home/zachary/.cargo/bin:$PATH"
    '';

    # Functions (from rc.xsh)
    initContent = ''
      # extract: archive extractor (ported from xonsh _extract)
      extract() {
          if [ -z "$1" ]; then
              print "Please enter the name of a file"
              return
          fi
          local filename=$1
          if [ ! -e "$filename" ]; then
              print "Error: File does not exist"
              return
          fi
          case "$filename" in
              *.tar.bz2|*.tbz2)  tar xjf "$filename" ;;
              *.tar.gz|*.tgz)    tar xzf "$filename" ;;
              *.rar)             unrar x "$filename" ;;
              *.gz)              gunzip "$filename" ;;
              *.tar)             tar xf "$filename" ;;
              *.zip)             unzip "$filename" ;;
              *.7z)              7z x "$filename" ;;
              *)                 print "This file was not able to be extracted" ;;
          esac
      }

      # checkport: report whether a TCP/UDP port is in use (ported from xonsh _checkport)
      checkport() {
          local port=$1
          if ! command -v ss >/dev/null 2>&1 && ! command -v lsof >/dev/null 2>&1; then
              print "Please install ss or lsof to use this function"
              return
          fi
          if ss -tuln | grep -qE ":$port([[:space:]]|$)"; then
              print "Port $port is TAKEN"
          else
              print "Port $port is free to use!"
          fi
      }
    '';

    # Aliases (from aliases.xsh)
    shellAliases = {
      # General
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

      # Config / workflow (migrated from the xonsh meta-aliases to zsh)
      # 'config' now opens the zsh Nix module; 'reload' restarts the shell.
      config = "zeditor ~/nix-config/home-manager/common/zsh/default.nix";
      reload = "exec zsh";

      # Gaming
      fa = "ferium add";
      fr = "ferium remove";
      fup = "ferium upgrade";

      # Mounting
      mountall = "sudo mount -av";
      remountnfs = "sudo umount /mnt/nfs && sudo mount -av";

      # Git
      lg = "lazygit";

      # Docker
      ldock = "lazydocker";
      dockcdown = "docker compose stop && docker compose down";
      dockcup = "docker compose up -d";
      dockcrestart = "docker compose restart";
      dockupdate = "docker compose stop && docker compose pull && docker compose up -d";

      # Ls (eza is in system packages)
      ls = "eza -al --color=always --group-directories-first --icons=always";
      la = "eza -a --color=always --group-directories-first --icons=always";
      ll = "eza -l --color=always --group-directories-first --icons=always";
      lt = "eza -aT --color=always --group-directories-first --icons=always";

      # NixOS (rebuild wrapper migrated from xonsh to zsh)
      nrt = "~/nix-config/rebuild.zsh test";
      nrs = "~/nix-config/rebuild.zsh switch";
      nrb = "~/nix-config/rebuild.zsh boot";
      nrbd = "~/nix-config/rebuild.zsh dry-build";
      nrba = "~/nix-config/rebuild.zsh dry-activate";
      nrbr = "~/nix-config/rebuild.zsh dry-run";
      upflake = "cd ~/nix-config && nix flake update";
      upplasma = "~/nix-config/plasma-update.zsh";
    };
  };
}
