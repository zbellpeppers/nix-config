# config.nu — king's interactive shell config (nushell; the active shell
# since 2026-12-12). Ported from xonsh rc.xsh + aliases.xsh, now archived at
# archive/xonsh/hm-config/:
#
# Mapped from xonsh:
#   $XONSH_HISTORY_SIZE (50000,'commands') -> history.max_size
#   $AUTO_CD = True                        -> auto_cd_implicit
#   starship / zoxide init                 -> wired in default.nix + starship module
#
# No nushell equivalent (intentionally omitted): $XONSH_AUTOPAIR,
#   $XONSH_HISTORY_MATCH_ANYWHERE, HISTCONTROL=ignoredups (no dedup option).
#   $COMPLETIONS_CONFIRM is already nushell's default (tab inserts, never runs).

$env.config.history.max_size = 25000
$env.config.auto_cd_implicit = true

# --- highlighting (One Dark Pro + typo red) ---

# Vendored nu_scripts theme (auto-activate stripped — nu colors only, the
# terminal palette stays foot's). Module name = file basename → `onedark`.
use ~/.config/nushell/themes/onedark.nu
$env.config.color_config = (onedark)

# Live external-command resolution while typing: a head word that doesn't
# resolve to a command (typo, e.g. `nrrs`) renders in red before Enter;
# existing commands keep the theme's cyan.
$env.config.highlight_resolved_externals = true
$env.config.color_config = ($env.config.color_config
  | upsert shape_external { fg: '#e06c75' attr: 'b' })

# fish-style autosuggestions (≈ engine_autosuggest): gray ghost text after the
# cursor. Sources, in order: most recent history command extending the buffer;
# nushell's own completions (commandline complete, matched against the whole
# line OR the current token); cwd entries (dirs first) — nushell's cd
# completer only fires on path-like tokens (./D, ~/D), never bare "D".
# → / End accepts the whole hint, Ctrl+→ one word. Hints only when the cursor
# is at end-of-line. %ls bypasses the `ls` alias below (eza prints text, not
# the record table the fallback filters on).
$env.config.show_hints = true
$env.config.hinter.closure = {|ctx|
  let line = $ctx.line
  let pos = $ctx.pos
  if ($line | is-empty) or ($pos != ($line | str length)) {
    null
  } else {
    let hist = (history | last 1000 | get command | reverse | where {|c| $c starts-with $line } | first)
    if $hist != null {
      $hist | str substring ($line | str length)..
    } else {
      let token = ($line | split row --regex '\s+' | last)
      if ($token | is-empty) {
        null
      } else {
        let comp = ($line | commandline complete | where {|c| ($c starts-with $line) or ($c starts-with $token) } | sort | first)
        if $comp != null {
          if ($comp | str starts-with $line) {
            $comp | str substring ($line | str length)..
          } else {
            $comp | str substring ($token | str length)..
          }
        } else {
          let dirs = (%ls | where {|e| ($e.type == "dir") and ($e.name | str starts-with $token) } | get name | sort)
          if ($dirs | length) > 0 {
            $"($dirs | first)/" | str substring ($token | str length)..
          } else {
            let files = (%ls | where {|e| ($e.type == "file") and ($e.name | str starts-with $token) } | get name | sort)
            if ($files | length) > 0 {
              $files | first | str substring ($token | str length)..
            } else {
              null
            }
          }
        }
      }
    }
  }
}

# --- custom commands (extract / checkport + the &&-aliases from aliases.xsh) ---

def extract [filename?: string] {
    if $filename == null {
        print "Please enter the name of a file"
        return
    }
    if not ($filename | path exists) {
        print "Error: File does not exist"
        return
    }
    let name = ($filename | str lowercase)
    if ($name | str ends-with ".tar.bz2") or ($name | str ends-with ".tbz2") {
        tar xjf $filename
    } else if ($name | str ends-with ".tar.gz") or ($name | str ends-with ".tgz") {
        tar xzf $filename
    } else if ($name | str ends-with ".rar") {
        unrar x $filename
    } else if ($name | str ends-with ".gz") {
        gunzip $filename
    } else if ($name | str ends-with ".tar") {
        tar xf $filename
    } else if ($name | str ends-with ".zip") {
        unzip $filename
    } else if ($name | str ends-with ".7z") {
        7z x $filename
    } else {
        print "This file was not able to be extracted"
    }
}

def checkport [port: string] {
    let taken = (^ss -tuln | lines | any {|line| $line | str contains $":($port)" })
    if $taken {
        print $"Port ($port) is TAKEN"
    } else {
        print $"Port ($port) is free to use!"
    }
}

# `;` sequencing + nushell raise-on-failure gives the xonsh `&&` stop-on-failure.
def remountnfs [] {
    sudo umount /mnt/nfs
    sudo mount -av
}

# --- aliases (built-in `alias`, single-command; absolute paths for scripts) ---

# General
alias wget = wget -c
alias grep = grep --color=auto
alias fgrep = fgrep --color=auto
alias egrep = egrep --color=auto
alias hw = lshw -short
alias ports = ss -tulanp
alias reboot = systemctl reboot
alias shutdown = systemctl shutdown
alias poweroff = systemctl poweroff
alias halt = systemctl halt

# systemd (system)
alias scstat = sudo systemctl status
alias scstart = sudo systemctl start
alias scstop = sudo systemctl stop
alias screstart = sudo systemctl restart
alias scenable = sudo systemctl enable
alias scdisable = sudo systemctl disable
alias screload = sudo systemctl reload
alias scdreload = sudo systemctl daemon-reload

# systemd (user)
alias uscstat = systemctl --user status
alias uscstart = systemctl --user start
alias uscstop = systemctl --user stop
alias uscrestart = systemctl --user restart
alias uscenable = systemctl --user enable
alias uscdisable = systemctl --user disable
alias uscreload = systemctl --user reload
alias uscdreload = systemctl --user daemon-reload

# config editing (this nushell section)
alias config = zeditor /home/zachary/nix-config/home-manager/common/configs/nushell/config.nu
alias confal = zeditor /home/zachary/nix-config/home-manager/common/configs/nushell/env.nu

# mounting
alias mountall = sudo mount -av

# docker
alias ldock = lazydocker
alias dockcup = docker compose up -d
alias dockcrestart = docker compose restart
def dockcdown [] {
    docker compose stop
    docker compose down
}
def dockupdate [] {
    docker compose stop
    docker compose pull
    docker compose up -d
}

# eza (shadows the builtin ls)
alias lt = eza -aT --color=always --group-directories-first --icons=always

# nixos rebuild (human entrypoint; agents verify/apply via nix-agent MCP)
alias nrt = /home/zachary/nix-config/rebuild.nu test
alias nrs = /home/zachary/nix-config/rebuild.nu switch
alias nrb = /home/zachary/nix-config/rebuild.nu boot
alias nrbd = /home/zachary/nix-config/rebuild.nu dry-build
alias nrba = /home/zachary/nix-config/rebuild.nu dry-activate
alias nrbr = /home/zachary/nix-config/rebuild.nu dry-run
def upflake [] {
    cd ~/nix-config
    nix flake update
}
