{ pkgs, ... }:
{
  # fish (https://fishshell.com/) — a modern, user-friendly interactive shell.
  # This is the port of the xonsh config (home-manager/common/configs/xonsh/,
  # rc.xsh + aliases.xsh) to the fish home-manager module, mirroring the
  # structure of the shed module (home-manager/common/configs/shed/).
  #
  # Dropped from the xonsh config (no fish equivalent):
  #   - xontrib load vox / jedi / direnv   (Python completions & dir envs)
  #   - $XONSH_COLOR_STYLE                 (terminal theme)
  #   - $COMPLETIONS_CONFIRM / auto-suggest (fish already inserts on tab and
  #                                          shows completion hints)
  #   - $AUTO_CD = true                    (fish only auto-cds to path-like
  #                                          words, not bare directory names)
  #   - $XONSH_AUTOPAIR                    (fish auto-closes brackets)
  #   - $XONSH_SHOW_TRACEBACK              (fish always shows full tracebacks)
  #   - $XONSH_HISTORY_BACKEND = sqlite    (fish history is a plain text file)
  #   - $HISTCONTROL = {ignoredups}        (ported via fish_should_add_to_history)
  #   - OS detection + debian aliases      (NixOS host only, per request)
  #   - confal                             (aliases now live in this module)

  programs.fish = {
    enable = true;

    plugins = [
      {
        name = "bass";
        src = pkgs.fishPlugins.bass;
      }
      {
        name = "virtualfish";
        src = pkgs.fetchFromGitHub {
          owner = "justinmayer";
          repo = "virtualfish";
          rev = "2.5.9";
          sha256 = "sha256-xIQ3jLOVIA3qtmRlKC9+UcsNXVJ9FesHNlFJBkqRnmo=";
        };
      }
      {
        name = "pisces";
        src = pkgs.fishPlugins.pisces;
      }
    ];
    ## Aliases (xonsh aliases.xsh, nixos host set)
    shellAliases = {
      # General
      wget = "wget -c";
      grep = "grep --color=auto";
      fgrep = "fgrep --color=auto";
      egrep = "egrep --color=auto";
      hw = "lshw -short";
      ports = "ss -tulanp";
      reboot = "sudo systemctl reboot";
      shutdown = "sudo systemctl shutdown";
      poweroff = "sudo systemctl poweroff";
      halt = "sudo systemctl halt";

      # Systemd
      scstat = "sudo systemctl status";
      scstart = "sudo systemctl start";
      scstop = "sudo systemctl stop";
      screstart = "sudo systemctl restart";
      scenable = "sudo systemctl enable";
      scdisable = "sudo systemctl disable";
      screload = "sudo systemctl reload";
      scdreload = "sudo systemctl daemon-reload";

      # Systemd user
      uscstat = "systemctl --user status";
      uscstart = "systemctl --user start";
      uscstop = "systemctl --user stop";
      uscrestart = "systemctl --user restart";
      uscenable = "systemctl --user enable";
      uscdisable = "systemctl --user disable";
      uscreload = "systemctl --user reload";
      uscdreload = "systemctl --user daemon-reload";

      # fish (xonsh "Xonsh" section, nixos branch)
      config = "hx /home/zachary/nix-config/home-manager/common/configs/fish/default.nix";
      reload = "exec fish";

      # Gaming
      necesse_up = "/home/zachary/.steam/debian-installation/steamapps/common/'Necesse Dedicated Server'/StartServer-nogui.sh";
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

      # Ls (eza is in system/packages, so the runtime check is unneeded)
      ls = "eza -al --color=always --group-directories-first --icons=always";
      la = "eza -a --color=always --group-directories-first --icons=always";
      ll = "eza -l --color=always --group-directories-first --icons=always";
      lt = "eza -aT --color=always --group-directories-first --icons=always";

      # NixOS (aliases.xsh "OS Specific -> Nixos")
      nrt = "/home/zachary/nix-config/rebuild.fish test";
      nrs = "/home/zachary/nix-config/rebuild.fish switch";
      nrb = "/home/zachary/nix-config/rebuild.fish boot";
      nrbd = "/home/zachary/nix-config/rebuild.fish dry-build";
      nrba = "/home/zachary/nix-config/rebuild.fish dry-activate";
      nrbr = "/home/zachary/nix-config/rebuild.fish dry-run";
      upflake = "cd /home/zachary/nix-config && nix flake update";
      upplasma = "/home/zachary/nix-config/plasma-update.bash";
    };

    ## Functions (xonsh rc.xsh _extract / _checkport, ported to fish)
    functions = {
      extract = {
        body = ''
          if test (count $argv) -eq 0
            echo "Please enter the name of a file"
            return
          end
          set -l filename $argv[1]
          if not test -e $filename
            echo "Error: File does not exist"
            return
          end
          set -l name_lower (string lower $filename)
          switch $name_lower
            case '*.tar.bz2' '*.tbz2'
              tar xjf $filename
            case '*.tar.gz' '*.tgz'
              tar xzf $filename
            case '*.rar'
              unrar x $filename
            case '*.gz'
              gunzip $filename
            case '*.tar'
              tar xf $filename
            case '*.zip'
              unzip $filename
            case '*.7z'
              7z x $filename
            case '*'
              echo "This file was not able to be extracted"
          end
        '';
        description = "Extract an archive (tar/gz/rar/zip/7z)";
      };

      checkport = {
        body = ''
          if test (count $argv) -eq 0
            echo "Please enter a port"
            return
          end
          set -l port $argv[1]
          if command -q ss
            if ss -tuln | string match -q -- "*:$port *"
              echo "Port $port is TAKEN"
            else
              echo "Port $port is free to use!"
            end
          else if command -q lsof
            if lsof -nP -iTCP:$port -sTCP:LISTEN >/dev/null 2>&1
              echo "Port $port is TAKEN"
            else
              echo "Port $port is free to use!"
            end
          else
            echo "Please install ss or lsof to use this function"
          end
        '';
        description = "Report whether a port is in use (ss preferred, lsof fallback)";
      };

      # Skips consecutive duplicate history entries
      # (xonsh: $HISTCONTROL = {ignoredups}). fish_should_add_to_history is
      # called before a command is added; returning 1 prevents the add.
      fish_should_add_to_history = {
        body = ''
          set -l last (history --max 1)
          if test "$last" = "$argv"
            return 1
          end
          return 0
        '';
      };
    };

    ## Shell init: editor + PATH additions (xonsh rc.xsh "Enviorment" section)
    shellInit = ''
      # Editor (xonsh: $EDITOR / $VISUAL = "hx")
      set -gx EDITOR hx
      set -gx VISUAL hx

      # $PATH.append(...): .local/bin, go/bin, .cargo/bin
      fish_add_path -a ~/.local/bin
      fish_add_path -a ~/go/bin
      fish_add_path -a ~/.cargo/bin
    '';
  };

  programs = {
    starship.enableFishIntegration = true;
    zoxide = {
      enable = true;
      enableFishIntegration = true;
    };
  };
}
