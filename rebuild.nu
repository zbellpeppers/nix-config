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
#   Flags that start with `-` must follow `--` (nushell 0.116 script parsing):
#     ./rebuild.nu switch -- -p
#
# Behaviour:
#   1. Backs up /etc/nixos to a temp dir (safety net).
#   2. Syncs ~/nix-config -> /etc/nixos.
#   3. Runs `sudo nixos-rebuild <command> [flags...]` from /etc/nixos.
#   4. On success: syncs flake.lock back, optionally git commit+push
#      (switch/boot) and runs `nvd diff` (switch/boot/test).
#   5. On failure: restores /etc/nixos from the backup and exits 1.
#
# Nushell 0.116 notes:
#   * Script arguments come through `def main [...]` — script mode has no
#     $args/$env.ARGS, so the old env-var handoff is gone.
#   * All externals are piped through `| complete` so a failing step records
#     its exit code instead of aborting the script before /etc/nixos can be
#     restored.
#   * `temp_build` and `real_user` are defined outside the `try` block:
#     variables inside a try don't leak into the finally block.
#   * `finally` fires on both `exit` and uncaught errors, so the temp backup
#     is always chowned back to the user and removed (zsh: trap ... EXIT).

# --- Config ---
let nix_etc = "/etc/nixos"
let nix_home = ($env.HOME + "/nix-config")

# --- Helpers ---

# Runs `sudo rsync -a --delete $src $dst`, printing the same line as the
# zsh version. Returns the `complete` record (callers check .exit_code).
def backup [src: string, dst: string] {
  print $"↔️Syncing ($src) TO ($dst)"
  ^sudo rsync -a --delete $src $dst | complete
}

# Runs nixos-rebuild from /etc/nixos after clearing any local git state.
# Returns nixos-rebuild's exit code (0 = success).
def build [command: string, ...flags: string] {
  cd $nix_etc
  ^sudo rm -rf ./.git ./.gitignore | complete | ignore
  ^sudo nixos-rebuild $command ...$flags | complete | get exit_code
}

# git add/commit/push in the config repo, tolerating "nothing to commit"
# and a failing push (commit stays local, matching the zsh version).
def git-actions [message: string] {
  print "Beginning git actions."
  cd $nix_home
  let add = (git add . | complete)
  if $add.exit_code != 0 {
    print $"⚠️  git add failed, exit code ($add.exit_code)"
    return
  }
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
# The zsh version used `eza -l -t created`; nushell's ls only exposes
# modified, which is set when the link is created and is a good proxy.
# (0.116: ls has a `name` column holding the full path — no `path` column.)
def newest-system [] {
  let newest = (
    ls /nix/var/nix/profiles/system*-link
    | sort-by modified --reverse
    | first
    | get name
  )
  # NB: a string piped into an external goes to its stdin, not argv —
  # the path must be passed as a variable.
  ^readlink -f $newest | str trim
}

# Interactive commit-message prompt, with a non-TTY fallback (piped input
# makes `input` raise an I/O error in 0.116).
def ask-commit-message [] {
  try {
    input "Please input your commit message: " | str trim
  } catch {
    print -n "Please input your commit message: "
    ^cat | lines | first | default "" | str trim
  }
}

# --- Main ---
def main [command: string = "switch", ...flags: string] {
  let do_git  = $command in ["switch", "boot"]
  let do_diff = $command in ["switch", "boot", "test"]

  let user = (^logname | str trim)
  let real_user = if $user == "" { $env.USER } else { $user }

  let temp_build = (^mktemp -d | str trim)
  # Script-local flag: closures (catch/finally) can't capture `mut` variables,
  # so the deploy state is shared via the environment instead.
  $env.REBUILD_DEPLOYED = false

  try {
    print $"Creating safety backup of system state to ($temp_build)..."
    let b = (backup ($nix_etc + "/") ($temp_build + "/"))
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
      ($nix_home + "/") ($nix_etc + "/")
      | complete
    )
    if $c.exit_code != 0 {
      print "Deploying config to /etc/nixos failed — restoring from backup."
      backup ($temp_build + "/") ($nix_etc + "/")
      exit 1
    }
    $env.REBUILD_DEPLOYED = true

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
      let f1 = (^sudo rsync -a ($nix_etc + "/flake.lock") ($nix_home + "/") | complete)
      if $f1.exit_code != 0 { print $"⚠️  flake.lock sync failed, exit code ($f1.exit_code)" }
      let f2 = (^sudo chown -R ($real_user):users ($nix_home + "/flake.lock") | complete)
      if $f2.exit_code != 0 { print $"⚠️  flake.lock chown failed, exit code ($f2.exit_code)" }

      if $do_git {
        let message = ask-commit-message
        if $message != "" {
          git-actions $message
        } else {
          print "No commit message provided. Skipping Git Actions"
        }
      }

      if $do_diff {
        let current_sys = if $command == "boot" {
          try { newest-system } catch { "" }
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
      print $"Rebuild FAILED: nixos-rebuild indicated a build failure, exit code ($rc). Please check your terminal."
      print "Restoring original system state from backup..."
      backup ($temp_build + "/") ($nix_etc + "/")
      exit 1
    }
  } catch { |e|
    print $"Rebuild aborted unexpectedly: ($e.msg)"
    if $env.REBUILD_DEPLOYED {
      print "Restoring original system state from backup..."
      backup ($temp_build + "/") ($nix_etc + "/")
    }
    exit 1
  } finally {
    # Chown any temp backup back to the user, then remove it (zsh: trap EXIT).
    ^sudo chown -R $real_user $temp_build err> /dev/null | complete | ignore
    ^rm -rf $temp_build err> /dev/null | complete | ignore
  }
}
