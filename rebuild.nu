#!/usr/bin/env nix-shell
#!nix-shell -i nu -p nushell

const GIT_COMMANDS = ["boot" "switch"]
const ETC_NIX_DIR = "/etc/nixos"

def build_command [
  command: string
  ...flags: string
] {
  cd $"($ETC_NIX_DIR)"
  sudo rm -rf ./.git
  sudo rm -rf ./.gitignore
  ^sudo nixos-rebuild $command ...$flags
}

def backup_helper [
  backup_dir: string
] {
  mkdir $backup_dir
  ^sudo rsync -a $"($ETC_NIX_DIR)/" $backup_dir
}

def git_action_helper [commit_msg: string] {
  cd $"($env.HOME)/nix-config"
  ^git add .
  ^git commit -m $commit_msg
  ^git push
}

def main [
  command: string="switch"
  ...flags: string
] {
  let nix_conf_dir = $"($env.HOME)/nix-config"
  let backup_time = date now | format date "%Y-%m-%d_%H:%M:%S"
  let nix_backup_dir = $"($env.HOME)/backups/nixos/($backup_time)"

  print $"Backing up current /etc/nixos config to ($nix_backup_dir)"
  backup_helper $nix_backup_dir

  let do_git_actions = ($command in $GIT_COMMANDS)

  print $"Beginning nixos-rebuild with: ($command) ($flags)"

  try {
    ^sudo rsync -a $"($env.HOME)/nix-config/" "/etc/nixos/"
    build_command $command ...$flags
    print "Rebuild was SUCCESSFUL!"
    print "Copying over an updated flake.lock"
    ^sudo cp -f $"($ETC_NIX_DIR)/flake.lock" $"($env.HOME)/nix-config/"

    if $do_git_actions {
      print "Preparing to run git actions. Please add your git commit message:"
      let commit_msg = (input)
      git_action_helper $commit_msg
    } else {
      print $"The command: ($command) was detected. Skipping git actions."
    }

    print "Cleaning up old backup"
    sudo rm -rf $nix_backup_dir

  } catch {
    print "Nixos rebuild FAILED. See error logs for details."
    print "Restoring from backup..."
    ^sudo rsync -a --delete $"($nix_backup_dir)/" $"($ETC_NIX_DIR)/"
  }
}

