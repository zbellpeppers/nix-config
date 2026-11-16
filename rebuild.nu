#!/usr/bin/env nu
#
# rebuild.nu — NixOS rebuild wrapper (ported from rebuild.xsh / rebuild.zsh)
#
# Usage: rebuild.nu [command] [flags...]
#   command (default: switch):
#     switch          build + switch  (git commit+push, nvd diff)
#     boot            build + boot    (git commit+push, nvd diff)
#     test            build + test    (nvd diff, no git)
#     dry-build       nixos-rebuild dry-build
#     dry-activate    nixos-rebuild dry-activate
#     dry-run         nixos-rebuild dry-run
#
# Behaviour:
#   1. Backs up /etc/nixos to a temp dir (safety net).
#   2. Syncs ~/nix-config -> /etc/nixos.
#   3. Runs `sudo nixos-rebuild <command> [flags...]` from /etc/nixos.
#   4. On success: syncs flake.lock back, optionally git commit+push
#      (switch/boot) and runs `nvd diff` (switch/boot/test).
#   5. On failure: restores /etc/nixos from the backup and exits 1.
#
# Nushell notes:
#   * No && operator and no reliable way to read script argv in 0.116, so all
#     step sequencing is done with `| complete` + exit-code checks.
#   * The whole main flow runs inside `try/finally`: `finally` fires on both
#     normal `exit` and uncaught errors, which gives us the same
#     "chown the temp backup back and delete it" cleanup the zsh version did
#     with `trap ... EXIT`.
#   * All bare externals (rsync, git, ...) are captured with `| complete` so
#     a failing step raises a catchable error instead of aborting the script
#     mid-flight (which would skip the /etc/nixos restore).

# --- Config ---
let nix_etc = "/etc/nixos"
let nix_home = ($env.HOME + "/nix-config")

# --- Helpers ---

# Runs `sudo rsync -a --delete $src $dst`, printing the same line as before.
def backup [src: string, dst: string] {
  print $"↔️Syncing ($src) TO ($dst)"
  ^sudo rsync -a --delete $src $dst | complete
}

# Runs nixos-rebuild from /etc/nixos after clearing any local git state.
# Returns nixos-rebuild's exit code (0 = success).
def build [command: string, ...flags: string] {
  cd $nix_etc
  ^sudo rm -rf ./.git ./.gitignore | complete
  ^sudo nixos-rebuild $command ...$flags | complete | get exit_code
}

# git add/commit/push in the config repo, tolerating "nothing to commit"
# and a failing push (commit stays local, matching the zsh version).
def git-actions [message: string] {
  print "Beginning git actions."
  cd $nix_home
  let add = (git add . | complete)
  if $add.exit_code != 0 { print $"⚠️  git add failed (exit ($add.exit_code))"; return }
  let commit = (git commit -m $message | complete)
  if $commit.exit_code != 0 {
    print "⚠️  Nothing to commit (no changes staged)."
    return
  }
  let push = (git push | complete)
  if $push.exit_code != 0 {
    print "⚠️  Push failed — committed locally, not pushed. Check the remote and retry."
  }
}

# Resolved path of the newest system profile (post-boot current system).
def newest-system [] {
  ls /nix/var/nix/profiles/system*-link
  | sort-by modified --reverse
  | first
  | get name
  | ^readlink -f
}

# --- Main ---
try {
  # nushell 0.116 script mode doesn't expose $args, so the caller (the _rebuild
  # wrapper in config.nu) passes the command name and any flags as parameters.
  let command = $env.REBUILD_COMMAND?
  let flags: list<string> = $env.REBUILD_FLAGS? | default []

  let do_git  = $command in ["switch", "boot"]
  let do_diff = $command in ["switch", "boot", "test"]

  let user = (^logname | str trim)
  let real_user = if $user == "" { $env.USER } else { $user }

  let temp_build = (^mktemp -d | str trim)

  print $"Creating safety backup of system state to ($temp_build)..."
  let b = (backup $nix_etc "/" $temp_build "/")
  if $b.exit_code != 0 {
    print "Backing up /etc/nixos failed — aborting before touching anything."
    exit 1
  }

  print "Copying new config to /etc/nixos..."
  # Only deploy what Nix needs; exclude repo junk (VCS, index, local dirs).
  # A .git in /etc/nixos breaks nixos-rebuild with stale-snapshot errors.
  let c = (
    ^sudo rsync -a --delete
    --exclude .git --exclude .codebase-memory
    --exclude projects --exclude archive --exclude result
    $nix_home "/" $nix_etc "/"
    | complete
  )
  if $c.exit_code != 0 {
    print "Deploying config to /etc/nixos failed — restoring from backup."
    backup $temp_build "/" $nix_etc "/" | complete
    exit 1
  }

  print "Capturing current system packages."
  let old_sys = (^readlink -f /run/current-system | str trim)

  print $"Attempting rebuild with command: ($command) ($flags | str join ' ')"

  let rc = (build $command ...$flags)
  if $rc == 0 {
    print ""
    print "✅Rebuild SUCCESSFUL!"
    print ""

    # Sync flake.lock back in case of any flake changes
    print "🔒Updating flake.lock in home directory..."
    let f1 = (^sudo rsync -a ($nix_etc + "/flake.lock") $nix_home "/" | complete)
    if $f1.exit_code != 0 { print $"⚠️  flake.lock sync failed (exit ($f1.exit_code))" }
    let f2 = (^sudo chown -R ($real_user):users ($nix_home + "/flake.lock") | complete)
    if $f2.exit_code != 0 { print $"⚠️  flake.lock chown failed (exit ($f2.exit_code))" }

    if $do_git {
      print -n "Please input your commit message: "
      let message = (input) | str trim
      if $message != "" {
        git-actions $message
      } else {
        print "No commit message provided. Skipping Git Actions"
      }
    }

    if $do_diff {
      let current_sys = if $command == "boot" {
        (newest-system) | str trim
      } else {
        (^readlink -f /run/current-system | str trim)
      }
      if $current_sys != "" and $old_sys != $current_sys {
        nvd diff $old_sys $current_sys | complete | ignore
      }
    }

    exit 0
  } else {
    print ""
    print $"Rebuild FAILED: nixos-rebuild indicated a build failure (exit ($rc)). Please check your terminal."
    print "Restoring original system state from backup..."
    backup $temp_build "/" $nix_etc "/" | complete | ignore
    exit 1
  }
} catch { |e|
  print $"Rebuild aborted unexpectedly: ($e.msg)"
  exit 1
} finally {
  # Chown any temp backup back to the user, then remove it (zsh: trap EXIT).
  let t = $env.REBUILD_TEMP?
  if $t != null and $t != "" {
    ^sudo chown -R $real_user $t 2> /dev/null | complete | ignore
    ^rm -rf $t 2> /dev/null | complete | ignore
  }
}
