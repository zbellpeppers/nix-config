{ ... }:
{
  # shed (https://github.com/km-clay/shed) — a modern POSIX shell with a
  # modal line editor, SQLite history, autocmds, and a starship-able prompt.
  #
  # This is a port of the xonsh config (home-manager/common/configs/xonsh/,
  # rc.xsh + aliases.xsh). The `programs.shed.*` options are defined by the
  # shed flake's home-manager module (imported in hosts/default.nix) and
  # rendered into ~/.config/shed/shedrc.
  #
  # Dropped from the xonsh config (no shed equivalent):
  #   - xontrib load vox / jedi / direnv   (Python completions & dir envs)
  #   - $COMPLETIONS_CONFIRM               (shed: tab inserts, Enter runs)
  #   - $XONSH_AUTOPAIR, $XONSH_SHOW_TRACEBACK
  #   - $XONSH_HISTORY_BACKEND = sqlite    (shed history is SQLite natively)
  #   - $OS detection + darwin aliases     (NixOS host only, per request)
  #   - confal                             (aliases now live in default.nix)
  programs.shed = {
    enable = true;

    ## Environment (xonsh rc.xsh "Enviorment" section)
    environmentVars = {
      EDITOR = "hx";
      VISUAL = "hx";
    };

    ## Settings (xonsh rc.xsh "Xonsh settings" section)
    shopts = {
      core.autocd = true; # xonsh: $AUTO_CD
      history.ignore_dupes = true; # xonsh: $HISTCONTROL = {"ignoredups"}
      line.auto_suggest = true; # xonsh: $AUTO_SUGGEST_IN_COMPLETIONS
      # The shed HM module defaults this to true (shed's own default is false).
      # With the statline on, the line editor reserves the bottom two rows for
      # the (empty) status line and fills every row between the prompt and it
      # with dim vim-style `~` characters. Off = plain blank rows.
      statline.enable = false;
      prompt.expand_aliases = false;
    };

    ## Aliases (xonsh aliases.xsh, nixos host set)
    aliases = {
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

      # Systemd user
      uscstat = "systemctl --user status";
      uscstart = "systemctl --user start";
      uscstop = "systemctl --user stop";
      uscrestart = "systemctl --user restart";
      uscenable = "systemctl --user enable";
      uscdisable = "systemctl --user disable";
      uscreload = "systemctl --user reload";
      uscdreload = "systemctl --user daemon-reload";

      # shed (xonsh "Xonsh" section, nixos branch)
      config = "hx /home/zachary/nix-config/home-manager/common/configs/shed/default.nix";
      reload = "source ~/.config/shed/shedrc";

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

      # Ls (eza is in system/packages, so the xonsh runtime check is unneeded)
      ls = "eza -al --color=always --group-directories-first --icons=always";
      la = "eza -a --color=always --group-directories-first --icons=always";
      ll = "eza -l --color=always --group-directories-first --icons=always";
      lt = "eza -aT --color=always --group-directories-first --icons=always";

      # NixOS (aliases.xsh "OS Specific -> Nixos")
      nrt = "/home/zachary/nix-config/rebuild.xsh test";
      nrs = "/home/zachary/nix-config/rebuild.xsh switch";
      nrb = "/home/zachary/nix-config/rebuild.xsh boot";
      nrbd = "/home/zachary/nix-config/rebuild.xsh dry-build";
      nrba = "/home/zachary/nix-config/rebuild.xsh dry-activate";
      nrbr = "/home/zachary/nix-config/rebuild.xsh dry-run";
      upflake = "cd /home/zachary/nix-config && nix flake update";
      # The xonsh alias pointed at plasma-update.xsh, which doesn't exist;
      # the repo only has plasma-update.bash.
      upplasma = "/home/zachary/nix-config/plasma-update.bash";
    };

    ## Functions (xonsh rc.xsh _extract / _checkport, ported to POSIX)
    functions = {
      extract = ''
        if [ -z "$1" ]; then
          echo "Please enter the name of a file"
          return
        fi
        if [ ! -e "$1" ]; then
          echo "Error: File does not exist"
          return
        fi
        _name_lower=$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')
        case "$_name_lower" in
          *.tar.bz2 | *.tbz2) tar xjf "$1" ;;
          *.tar.gz | *.tgz)   tar xzf "$1" ;;
          *.rar)              unrar x "$1" ;;
          *.gz)               gunzip "$1" ;;
          *.tar)              tar xf "$1" ;;
          *.zip)              unzip "$1" ;;
          *.7z)               7z x "$1" ;;
          *)                  echo "This file was not able to be extracted" ;;
        esac
      '';

      checkport = ''
        if [ -z "$1" ]; then
          echo "Please enter a port"
          return
        fi
        if command -v ss >/dev/null 2>&1; then
          if ss -tuln | grep -Eq "[:.]$1\b"; then
            echo "Port $1 is TAKEN"
          else
            echo "Port $1 is free to use!"
          fi
        elif command -v lsof >/dev/null 2>&1; then
          if lsof -nP -iTCP:"$1" -sTCP:LISTEN >/dev/null 2>&1; then
            echo "Port $1 is TAKEN"
          else
            echo "Port $1 is free to use!"
          fi
        else
          echo "Please install ss or lsof to use this function"
        fi
      '';

      # zoxide jump commands. `zoxide init bash` (v0.10) is bash-only
      # ([[ ]], BASH_VERSINFO, mapfile, ...), so these are hand-rolled on
      # top of `zoxide query`, mirroring zoxide's own z/zi behavior.
      z = ''
        if [ $# -eq 0 ]; then
          cd ~
        elif [ "$1" = "-" ]; then
          cd ''${OLDPWD:-~}
        elif [ $# -eq 1 ] && cd -- "$1" 2>/dev/null; then
          return 0
        else
          _z_result=$(zoxide query --exclude "$PWD" -- "$@") && cd -- "$_z_result"
        fi
      '';

      zi = ''
        _z_result=$(zoxide query --interactive -- "$@") && cd -- "$_z_result"
      '';
    };

    ## PATH additions + starship prompt (xonsh rc.xsh)
    extraPreConfig = ''
      # xonsh rc.xsh: $PATH.append(...) for each of these
      for _p in "$HOME/.local/bin" "$HOME/go/bin" "$HOME/.cargo/bin"; do
        case ":$PATH:" in
          *":$_p:"*) ;;
          *) PATH="$PATH:$_p" ;;
        esac
      done
      export PATH

      # Starship (xonsh rc.xsh: execx($(starship init xonsh))).
      # shed re-expands PS1 before every prompt and evaluates command
      # substitutions each time, so no PROMPT_COMMAND-style hook is needed.
      # -s forwards the last exit status to starship's `status` module.
      # (cmd_duration is not ported: starship would need the last command's
      # duration; it can be fed via -d if a pre/post-cmd timing autocmd is
      # added here.)
      PS1='$(starship prompt -s "$?") '
    '';

    ## zoxide directory tracking — LEAVE AT THE END (as in the xonsh rc)
    extraPostConfig = ''
      # Replaces the PROMPT_COMMAND hook that `zoxide init bash` installs:
      # record every successful cd in zoxide's database.
      #
      # autocmd handler strings are expanded at REGISTRATION time, so the
      # handler must be a function (body expands at call time, when $PWD is
      # already the new directory).
      #
      # The guard keeps the hook single-registered: the NixOS module writes
      # /etc/shed/shedrc and the HM module writes ~/.config/shed/shedrc, and
      # shed sources both.
      if [ -z "''${_shed_zoxide_hook:-}" ]; then
        _shed_zoxide_hook=1
        _zoxide_add() { zoxide add -- "$PWD"; }
        autocmd post-change-dir '_zoxide_add'
      fi
    '';
  };
}
