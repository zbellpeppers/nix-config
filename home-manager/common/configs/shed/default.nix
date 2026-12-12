# shed — POSIX shell config; renders ~/.config/shed/shedrc. Both users' login
# shells + all repo scripting run on shed.
{ inputs, ... }:
{
  imports = [ inputs.shed.homeModules.shed ];

  programs.shed = {
    enable = true;

    ## Environment
    environmentVars = {
      EDITOR = "hx";
      VISUAL = "zeditor";
    };

    ## Settings
    shopts = {
      core.autocd = true;
      history.ignore_dupes = true;
      line.auto_suggest = true;
      statline.enable = false; # Remove all rows starting with ~ in terminal
      prompt.expand_aliases = false; # Stop aliases from being expanded into their full command
    };

    ## Aliases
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

      # shed (this file)
      config = "hx /home/zachary/nix-config/home-manager/common/configs/shed/default.nix";
      reload = "source ~/.config/shed/shedrc";

      # Mounting
      mountall = "sudo mount -av";
      remountnfs = "sudo umount /mnt/nfs && sudo mount -av";

      # Docker
      ldock = "lazydocker";
      dockcdown = "docker compose stop && docker compose down";
      dockcup = "docker compose up -d";
      dockcrestart = "docker compose restart";
      dockupdate = "docker compose stop && docker compose pull && docker compose up -d";

      ## ls
      ls = "eza -al --color=always --group-directories-first --icons=always";
      la = "eza -a --color=always --group-directories-first --icons=always";
      ll = "eza -l --color=always --group-directories-first --icons=always";
      lt = "eza -aT --color=always --group-directories-first --icons=always";

      ## NixOS
      nrt = "/home/zachary/nix-config/rebuild.sh test";
      nrs = "/home/zachary/nix-config/rebuild.sh switch";
      nrb = "/home/zachary/nix-config/rebuild.sh boot";
      nrbd = "/home/zachary/nix-config/rebuild.sh dry-build";
      nrba = "/home/zachary/nix-config/rebuild.sh dry-activate";
      nrbr = "/home/zachary/nix-config/rebuild.sh dry-run";
      upflake = "cd /home/zachary/nix-config && nix flake update";
      upplasma = "/home/zachary/nix-config/plasma-update.sh";
    };

    ## Functions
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

      # hand-rolled z/zi on `zoxide query` — zoxide init is bash-only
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

    ## PATH additions + starship prompt
    extraPreConfig = ''
      # wrappers first: setuid sudo/su must win over the unusable store
      # binary; shed doesn't source /etc/profile, so add it here.
      case ":$PATH:" in
        *":/run/wrappers/bin:"*) ;;
        *) PATH="/run/wrappers/bin:$PATH" ;;
      esac
      export PATH

      # PATH.append(...) for each of these
      for _p in "$HOME/.local/bin" "$HOME/go/bin" "$HOME/.cargo/bin"; do
        case ":$PATH:" in
          *":$_p:"*) ;;
          *) PATH="$PATH:$_p" ;;
        esac
      done
      export PATH

      # starship; shed re-expands PS1 each prompt (no hook needed);
      # -s forwards exit status.
      PS1='$(starship prompt -s "$?") '

      # ai-memory CLI (finalize-session, admin endpoints): the root bearer,
      # parsed out of the service's EnvironmentFile (owner zachary). Guarded:
      # other users can't read the file and simply get no token.
      if [ -r /run/agenix/ai_memory_env ]; then
        _aim_token=$(sed -n 's/^AI_MEMORY_AUTH_TOKEN=//p' /run/agenix/ai_memory_env | head -n 1)
        if [ -n "$_aim_token" ]; then
          export AI_MEMORY_AUTH_TOKEN="$_aim_token"
        fi
        unset _aim_token
      fi
    '';

    ## zoxide tracking — LEAVE AT THE END
    extraPostConfig = ''
      # record every cd in zoxide's db.
      # autocmd handlers expand at REGISTRATION time — pass a function.
      # Guard: NixOS + HM shedrc are both sourced; keep single-registered.
      if [ -z "''${_shed_zoxide_hook:-}" ]; then
        _shed_zoxide_hook=1
        _zoxide_add() { zoxide add -- "$PWD"; }
        autocmd post-change-dir '_zoxide_add'
      fi
    '';
  };
}
