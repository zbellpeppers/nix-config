# shed — POSIX shell for all repo scripting (xonsh migration complete).
# Enabled via the upstream home-manager module (wired in hosts/default.nix
# overlays for pkgs.shed). Renders ~/.config/shed/shedrc from the options
# below. zachary's login shell is bash (queen's stays xonsh); every repo
# script runs on shed, including the rebuild wrappers aliased below.
#
# Revived from the pre-removal config (commit c19c7d9^,
# home-manager/common/configs/shed/default.nix), updated to match the
# current xonsh aliases.xsh (rebuild.xsh / plasma-update.xsh paths) and
# trimmed of aliases for software no longer installed (ferium, lazygit,
# the Necesse server path). The xonsh-prewarmed `zellij` alias is
# deliberately absent — that wrapper launches a reserved *xonsh* session.
{ inputs, ... }:
{
  imports = [ inputs.shed.homeModules.shed ];

  programs.shed = {
    enable = true;

    ## Environment (xonsh rc.xsh "Enviorment" section)
    environmentVars = {
      EDITOR = "hx";
      VISUAL = "zeditor";
    };

    ## Settings (xonsh rc.xsh "Xonsh settings" section)
    shopts = {
      core.autocd = true;
      history.ignore_dupes = true;
      line.auto_suggest = true;
      statline.enable = false; # Remove all rows starting with ~ in terminal
      prompt.expand_aliases = false; # Stop aliases from being expanded into their full command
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

      # shed (this file)
      config = "hx /home/zachary/nix-config/home-manager/king/shed/default.nix";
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

      # Ls (eza is in system/packages, so the xonsh runtime check is unneeded)
      ls = "eza -al --color=always --group-directories-first --icons=always";
      la = "eza -a --color=always --group-directories-first --icons=always";
      ll = "eza -l --color=always --group-directories-first --icons=always";
      lt = "eza -aT --color=always --group-directories-first --icons=always";

      # NixOS (aliases.xsh "OS Specific -> Nixos")
      nrt = "/home/zachary/nix-config/rebuild.sh test";
      nrs = "/home/zachary/nix-config/rebuild.sh switch";
      nrb = "/home/zachary/nix-config/rebuild.sh boot";
      nrbd = "/home/zachary/nix-config/rebuild.sh dry-build";
      nrba = "/home/zachary/nix-config/rebuild.sh dry-activate";
      nrbr = "/home/zachary/nix-config/rebuild.sh dry-run";
      upflake = "cd /home/zachary/nix-config && nix flake update";
      upplasma = "/home/zachary/nix-config/plasma-update.xsh";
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
      # NixOS puts /run/wrappers/bin FIRST in PATH so setuid wrappers
      # (sudo, su) resolve before the store binary, which Nix refuses to
      # make setuid and so is unusable. shed does not source /etc/profile,
      # so the wrappers dir must be added here — same effect as
      # `export PATH="/run/wrappers/bin:$PATH"` in /etc/set-environment.
      case ":$PATH:" in
        *":/run/wrappers/bin:"*) ;;
        *) PATH="/run/wrappers/bin:$PATH" ;;
      esac
      export PATH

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
