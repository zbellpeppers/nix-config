#!/usr/bin/env nu

# Configuration
const VALID_COMMANDS = [
    "switch" "boot" "test" "build" "dry-activate" 
    "build-vm" "build-vm-with-bootloader" "build-image" "edit"
]

const GIT_SKIP_COMMANDS = [
    "test" "build" "dry-activate" "build-vm" 
    "build-vm-with-bootloader" "build-image" "edit"
]

# Grab the direct system path
def get-system-path [] {
    if ("/run/current-system" | path exists) {
        ^realpath /run/current-system
    } else {
        ""
    }
}

# Generate an update report
def generate-report [old_sys: string, new_sys: string, report_path: string] {
    if ($old_sys | is-empty) or ($new_sys | is-empty) {
        "No system comparison available" | save -f $report_path
        return
    }
    let header = $"NixOS System Update Report\n=========================\nDate: (date now)\nOld system: ($old_sys)\nNew system: ($new_sys)\n\nPackage Changes:\n---------------\n"
    
    # Use complete to capture output even during an error
    let diff_output = (do { ^nix store diff-closures $old_sys $new_sys } | complete)
    
    let content = if ($diff_output.stdout | str contains "→") {
        $diff_output.stdout
    } else {
        "No package changes detected."
    }

    $"($header)($content)" | save -f $report_path
}

def restore-backup [backup_path: string] {
    print $"⚠️  Restoring backup from ($backup_path)..."
    let backup_source = $"($backup_path)/nixos/"
    if ($backup_source | path exists) {
        try {
            ^sudo rsync -a --delete $backup_source /etc/nixos/
            print "✅ Backup restored successfully."
        } catch {
            print "❌ FATAL: Failed to restore backup via rsync."
            print "   Your backup is still located at: " $backup_path
            print "   You may need to restore manually."
        }
    } else {
        print $"❌ CRITICAL: Backup source not found at ($backup_source)"
    }
}

def main [
    command: string = "switch",
    ...args: string
] {
    if ($command not-in $VALID_COMMANDS) {
        error make { msg: $"Invalid command: '($command)'. Valid commands are: ($VALID_COMMANDS)" }
    }

    let log_dir = $"($env.HOME)/.cache/nixos-rebuild-logs"
    mkdir $log_dir
    let timestamp = (date now | format date "%Y%m%d-%H%M%S")
    let log_file = $"($log_dir)/rebuild-($timestamp).log"
    print $"📝 Logging to: ($log_file)"

    # Git perface
    let skip_git = ($command in $GIT_SKIP_COMMANDS)
    let commit_msg = if not $skip_git {
        print "Enter a commit message (or press Enter for default):"
        let input_msg = (input)
        if ($input_msg | is-empty) {
            $"nixos - build #($timestamp)"
        } else {
            $input_msg
        }
    } else {
        ""
    }

    if $skip_git {
        print $"Command '($command)' detected. Skipping git operations."
    }

    print "📸 Capturing current system state..."
    let old_system = (get-system-path)
    
    let backup_dir = (mktemp -d)
    print $"📦 Creating backup of /etc/nixos in ($backup_dir)..."
    ^sudo cp -r /etc/nixos $backup_dir

    let start_time = (date now)
    let nix_config_dir = $"($env.HOME)/nix-config"

    try {
        print "🔄 Syncing files from ~/nix-config to /etc/nixos..."
        ^sudo rsync -a --delete --exclude='.git' $"($nix_config_dir)/" /etc/nixos/
        
        # Main rebuild
        print $"🚀 Starting NixOS rebuild: ($command) ($args | str join ' ')"
        cd /etc/nixos
        let rebuild_cmd = $"sudo nixos-rebuild ($command) ($args | str join ' ')"
        ^script -e -q -c $rebuild_cmd $log_file

        # Check success / generate update report
        let end_time = (date now)
        let duration = ($end_time - $start_time)
        print $"\n✅ NixOS rebuild completed successfully in ($duration)!"
        if $command in ["switch" "boot" "test"] {
            let new_system = (get-system-path)
            let report_file = (mktemp --suffix .txt)

            generate-report $old_system $new_system $report_file
            print $"🗒️  Update report generated at: ($report_file)"
            
            let changes = (open $report_file | lines | where ($it | str contains "→"))
            if ($changes | is-not-empty) {
                print "📦 Preview of changes:"
                print ($changes | first 10 | str join "\n")
            }
        }

        # Cleanup
        ^sudo chown -R root:root /etc/nixos
        if ($backup_dir | path exists) { ^sudo rm -rf $backup_dir }
        if not $skip_git {
            cd $nix_config_dir
            print "🐙 Performing git operations..."
            try {
                ^git add .
                ^git commit -m $commit_msg
                ^git push
                print "✅ Changes committed and pushed."
            } catch {
                print "⚠️  Git operation didn't finish cleanly (likely nothing to commit)."
            }
        }
    } catch {
        print $"\n❌ Critical Failure! Check ($log_file) for details."
        restore-backup $backup_dir
        exit 1
    }
}