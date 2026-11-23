# Nushell configuration
# Ported from: xonsh rc.xsh + aliases.xsh (home-manager/common/xonsh/)
#
# PORTABLE by design — no Nix-specific syntax or machine-specific paths, so
# the same two files can be copied to a non-Nix box (e.g. Debian):
#     scp ~/.config/nushell/{config,env}.nu wifebox:~/.config/nushell/
# All OS-specific behavior is decided at RUNTIME below.
#
# Conventions chosen while porting:
#   * OS-specific commands carry an OS suffix (…-debian) so the right one is
#     autocompleted on the right machine, e.g. `update` -> `update-debian`.
#   * NixOS rebuild helpers keep their short names (nrs, nrt, …) and instead
#     carry an in-body OS guard (nushell can't conditionally define commands).
#   * Commands that used `&&` in xonsh are multi-line `def`s, because nushell
#     has no && operator: each step is captured with `| complete` and the next
#     step runs only if the previous one's exit code was 0.
#
# xonsh features with no nushell equivalent (dropped, kept for reference):
#   - xontrib load vox            (virtualenv switching; use your venv tool)
#   - $XONSH_COLOR_STYLE          (terminal theme, set in your terminal)
#   - $XONSH_AUTOPAIR             (auto-closing brackets)
#   - HISTCONTROL=ignoredups      (skip duplicate history entries; the sqlite
#                                   history backend below is the meaningful
#                                   half, but nushell has no dup-skip option)
#   - ls/la/ll/lt eza aliases     (use nushell's native `ls` / `ls -a` and the
#                                   external `tree` instead — see "RTFM")

# ---------------------------------------------------------------------------
# Settings (xonsh "Xonsh settings" section, where an equivalent exists)
# ---------------------------------------------------------------------------

# $XONSH_SHOW_TRACEBACK = True — nushell always shows full stack traces.

# $HISTCONTROL = {"ignoredups"} (sqlite half): keep history in a DB.
$env.config.history.file_format = "sqlite"

# $AUTO_CD = True — typing a bare directory name cds into it.
$env.config.auto_cd_implicit = true

# $COMPLETIONS_CONFIRM / $AUTO_SUGGEST_IN_COMPLETIONS = True — nushell already
# inserts (not executes) on tab and shows history/completion hints, so the only
# meaningful knob left is case-insensitive completion.
$env.config.completions.case_sensitive = false

# $EDITOR / $VISUAL are set in env.nu; also use it for `buffer-editor`.
$env.config.buffer_editor = "hx"

# Cosmetic defaults.
$env.config.show_banner = false
$env.config.table.mode = "rounded"

# ---------------------------------------------------------------------------
# Functions (xonsh rc.xsh: _extract, _checkport)
# ---------------------------------------------------------------------------

# extract: pick the right tool for an archive by extension.
def "extract" [filename?: string] {
  if $filename == null {
    print "Please enter the name of a file"
    return
  }
  let exists = try { $filename | path exists } catch { false }
  if not $exists {
    print "Error: File does not exist"
    return
  }
  match ($filename | str lowercase) {
    *".tar.bz2" => { ^tar xjf $filename },
    *".tbz2"    => { ^tar xjf $filename },
    *".tar.gz"  => { ^tar xzf $filename },
    *".tgz"     => { ^tar xzf $filename },
    *".rar"     => { ^unrar x $filename },
    *".7z"      => { ^7z x $filename },
    *".zip"     => { ^unzip $filename },
    *".gz"      => { ^gunzip $filename },
    *".tar"     => { ^tar xf $filename },
    _           => { print "This file was not able to be extracted" },
  }
}

# checkport: report whether a port is currently bound (ss preferred, lsof fallback).
def "checkport" [port: int] {
  let ss_missing   = try { which ss   | is-empty } catch { true }
  let lsof_missing = try { which lsof | is-empty } catch { true }
  let has_ss   = not $ss_missing
  let has_lsof = not $lsof_missing
  if not $has_ss and not $has_lsof {
    print "Please install ss or lsof to use this function"
    return
  }
  let pat = "^.*:" + ($port | into string) + "\\s"
  let ss_free   = if $has_ss { ^ss -tuln | lines | where { |l| $l =~ $pat } | is-empty } else { true }
  let lsof_free = if (not $has_ss) and $has_lsof { ^lsof -i :$port | lines | skip 1 | is-empty } else { true }
  let taken = (not $ss_free) or (not $lsof_free)
  if $taken {
    print $"Port ($port) is TAKEN"
  } else {
    print $"Port ($port) is free to use!"
  }
}

# ---------------------------------------------------------------------------
# OS detection (runtime, so this file stays copy-able to non-Nix machines)
# (xonsh: $OS = get_os_id() reading /etc/os-release)
# ---------------------------------------------------------------------------
let os_line = (
  try {
    open /etc/os-release
    | lines
    | where { |l| $l | str starts-with "ID=" }
    | get 0?
  } catch { null }
)
$env.OS = (
  $os_line
  | default "ID=unknown"
  | str replace "ID=" ""
  | str trim
  | str replace -a '"' ""
)

# NixOS repo root (shared by the rebuild helpers). The `let`s at top level are
# visible from every `def` below.
let os_repo = $env.HOME + "/nix-config"
let os_has_repo = try { $os_repo | path exists } catch { false }

# Guard helper for the NixOS rebuild commands: prints a message and returns
# true when we're NOT on nixos, so the caller can bail early.
def _nixos-only [name: string] {
  if $env.OS != "nixos" {
    print $"($name) is a NixOS-only command (current OS: ($env.OS))"
    return true
  }
  false
}

# ---------------------------------------------------------------------------
# NixOS: config/rebuild helpers (short names + in-body OS guard)
# The rebuild scripts live at the repo root with shebangs + exec bits, so they
# run from any shell. rebuild.xsh is the active implementation on purpose:
# it rsyncs the working tree to /etc/nixos, so new/untracked files work
# without git add. (rebuild.bash points nixos-rebuild at the flake checkout,
# which only sees committed content, and additionally does git commit+push.)
# plasma-update.bash is the current Plasma dumper (migrated from
# plasma-update.zsh).
# ---------------------------------------------------------------------------
# Runs ~/nix-config/rebuild.xsh <args...> (the guard is applied by the caller).
def _rebuild [...args: string] {
  let s = $os_repo + "/rebuild.xsh"
  ^$s ...$args
}
def nrt  [] { if (_nixos-only "nrt")  { return }; _rebuild test }
def nrs  [] { if (_nixos-only "nrs")  { return }; _rebuild switch }
def nrb  [] { if (_nixos-only "nrb")  { return }; _rebuild boot }
def nrbd [] { if (_nixos-only "nrbd") { return }; _rebuild dry-build }
def nrba [] { if (_nixos-only "nrba") { return }; _rebuild dry-activate }
def nrbr [] { if (_nixos-only "nrbr") { return }; _rebuild dry-run }
def upflake [] {
  if (_nixos-only "upflake") { return }
  # Runs `nix flake update` against the repo without changing your shell cwd.
  # (nix has no -C/--cwd flag; --flake selects the flake to operate on)
  ^nix flake update --flake $os_repo
}
def upplasma [] {
  if (_nixos-only "upplasma") { return }
  let s = $os_repo + "/plasma-update.bash"
  ^$s
}

# ---------------------------------------------------------------------------
# Editor openers — OS-aware (repo source on nixos, deployed file elsewhere).
# Uses zeditor explicitly; $EDITOR stays hx in env.nu (for agenix/helix).
# ---------------------------------------------------------------------------
def nuconf [] {
  let use_repo = ($env.OS == "nixos") and $os_has_repo
  let target = if $use_repo { $"($os_repo)/home-manager/common/nushell/config.nu" } else { $nu.config-path }
  ^zeditor $target
}
def nuenv [] {
  let use_repo = ($env.OS == "nixos") and $os_has_repo
  let target = if $use_repo { $"($os_repo)/home-manager/common/nushell/env.nu" } else { $nu.env-path }
  ^zeditor $target
}

# Reload: replace this process with a fresh nu that re-loads env.nu + config.nu
# (xonsh: reload = source rc.xsh — can't source config.nu from itself).
def reload [] { exec nu }

# ---------------------------------------------------------------------------
# Machine-specific: Necesse server launcher (guarded inside the def, no-op
# elsewhere — nushell can't conditionally define commands, so the check lives
# in the body rather than an `if` around the def).
# ---------------------------------------------------------------------------
let necesse = $"($env.HOME)/.steam/debian-installation/steamapps/common/Necesse Dedicated Server/StartServer-nogui.sh"
let necesse_exists = try { $necesse | path exists } catch { false }
def necesse_up [] {
  if not $necesse_exists {
    print "Necesse server launcher not found on this machine"
    return
  }
  ^$necesse
}

# ---------------------------------------------------------------------------
# Multi-step commands (xonsh used && — nushell has none, so use `| complete`)
# ---------------------------------------------------------------------------
def remountnfs [] {
  let r = (^sudo umount /mnt/nfs | complete)
  if $r.exit_code == 0 { ^sudo mount -av } else { print $"umount failed (exit ($r.exit_code)), not remounting" }
}
def dockcdown [] {
  let r = (docker compose stop | complete)
  if $r.exit_code == 0 { docker compose down }
}
def dockupdate [] {
  let a = (docker compose stop | complete)
  if $a.exit_code != 0 { return }
  let b = (docker compose pull | complete)
  if $b.exit_code != 0 { return }
  docker compose up -d
}

# ---------------------------------------------------------------------------
# Aliases (xonsh aliases.xsh)
# ---------------------------------------------------------------------------

# General
alias wget = wget -c
alias grep = grep --color=auto
alias fgrep = fgrep --color=auto
alias egrep = egrep --color=auto
alias hw = lshw -short
alias ports = ss -tulanp
alias reboot = sudo systemctl reboot
alias shutdown = sudo systemctl poweroff
alias poweroff = sudo systemctl poweroff
alias halt = sudo systemctl halt

# Systemd
alias scstat = sudo systemctl status
alias scstart = sudo systemctl start
alias scstop = sudo systemctl stop
alias screstart = sudo systemctl restart
alias scenable = sudo systemctl enable
alias scdisable = sudo systemctl disable
alias screload = sudo systemctl reload
alias scdreload = sudo systemctl daemon-reload

# Systemd User
alias uscstat = systemctl --user status
alias uscstart = systemctl --user start
alias uscstop = systemctl --user stop
alias uscrestart = systemctl --user restart
alias uscenable = systemctl --user enable
alias uscdisable = systemctl --user disable
alias uscreload = systemctl --user reload
alias uscdreload = systemctl --user daemon-reload

# Gaming
alias fa = ferium add
alias fr = ferium remove
alias fup = ferium upgrade

# Mounting
alias mountall = sudo mount -av

# Git
alias lg = lazygit

# Docker
alias ldock = lazydocker
alias dockcup = docker compose up -d
alias dockcrestart = docker compose restart

# Debian: apt helpers (suffixed -debian for portability / autocompletion).
# Note: these only do anything on Debian; on NixOS they'll just fail on `apt`.
alias "refresh-debian"    = sudo apt update
alias "update-debian"     = sudo apt update
alias "full-upgrade-debian" = sudo apt full-upgrade
alias "install-debian"    = sudo apt install
alias "search-debian"     = apt search
alias "remove-debian"     = sudo apt remove
alias "purge-debian"      = sudo apt purge
alias "list-debian"       = apt list --installed
alias "info-debian"       = apt show
alias "clean-debian"      = sudo apt auto-remove
alias "grubup-debian"     = sudo update-grub
alias "ratemirrors-debian" = sudo netselect-apt -t 5 -c US stable

# ---------------------------------------------------------------------------
# Prompt + zoxide — LEAVE AT THE END (as in the xonsh rc).
# Official integration: save each `init` output into vendor/autoload; nushell
# auto-loads those after config.nu. starship wants "nu", zoxide wants "nushell".
# ---------------------------------------------------------------------------
let starship_missing = try { which starship | is-empty } catch { true }
if not $starship_missing {
  ^starship init nu | save -f ($nu.data-dir | path join "vendor/autoload/starship.nu")
}

let zoxide_missing = try { which zoxide | is-empty } catch { true }
if not $zoxide_missing {
  ^zoxide init nushell | save -f ($nu.data-dir | path join "vendor/autoload/zoxide.nu")
}
