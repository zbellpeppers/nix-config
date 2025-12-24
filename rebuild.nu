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

# Helper to get the current system path
def get-system-path [] {
    if ("/run/current-system" | path exists) {
        ^realpath /run/current-system
    } else {
        ""
    }
}

# Helper to generate the report
def generate-report [old_sys: string, new_sys: string, report_path: string] {
    if ($old_sys | is-empty) or ($new_sys | is-empty) {
        "No system comparison available" | save -f $report_path
        return
    }

    let header = $"NixOS System Update Report\n=========================\nDate: (date now)\nOld system: ($old_sys)\nNew system: ($new_sys)\n\nPackage Changes:\n---------------\n"
    
    # We use 'complete' to capture output without stopping on error, 
    # though nix store diff-closures usually exits 0 even on empty diffs.
    let diff_output = (do { ^nix store diff-closures $old_sys $new_sys } | complete)
    
    let content = if ($diff_output.stdout | str contains "→") {
        $diff_output.stdout
    } else {
        "No package changes detected."
    }

    $"($header)($content)" | save -f $report_path
}

# Helper to restore backup
def restore-backup [backup_path: string] {
    print $"⚠️  Restoring backup from ($backup_path)..."
    ^sudo rm -rf /etc/nixos
    ^sudo cp -r $"($backup_path)/nixos" /etc/nixos
    ^sudo rm -rf $backup_path
    print "✅ Backup restored."
}

def main [
    command: string = "switch",      # The rebuild command (e.g., switch, boot)
    ...args: string       # Extra arguments passed to nixos-rebuild
] {
    # 1. Validation
    if ($command not-in $VALID_COMMANDS) {
        error make { msg: $"Invalid command: '($command)'. Valid commands are: ($VALID_COMMANDS)" }
    }
    let log_dir = $"($env.HOME)/.cache/nixos-rebuild-logs"
    mkdir $log_dir
    let timestamp = (date now | format date "%Y%m%d-%H%M%S")
    let log_file = $"($log_dir)/rebuild-($timestamp).log"

    print $"📝 Logging to: ($log_file)"

    # 2. Git Strategy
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

    # Capture State & Backup
    print "📸 Capturing current system state..."
    let old_system = (get-system-path)
    
    # Create temp backup dir
    let backup_dir = (mktemp -d)
    print $"📦 Creating backup of /etc/nixos in ($backup_dir)..."
    ^sudo cp -r /etc/nixos $backup_dir

    # Sync Config
    let nix_config_dir = $"($env.HOME)/nix-config"
    print "🔄 Syncing files from ~/nix-config to /etc/nixos..."
    ^sudo rsync -a --delete --exclude='.git' $"($nix_config_dir)/" /etc/nixos/

    # 5. Execute Rebuild (Wrapped in try/catch)
    let start_time = (date now)
    
    try {
        print $"🚀 Starting NixOS rebuild: ($command) ($args | str join ' ')"
        cd "/etc/nixos"
        ^sudo nixos-rebuild $command ...$args | ^tee -a $log_file
        
        # If we reached here, the build succeeded
        let end_time = (date now)
        let duration = ($end_time - $start_time)
        
        print $"\n✅ NixOS rebuild completed successfully in ($duration)!"

        # 6. Post-Success Actions
        if $command in ["switch" "boot"] {
            let new_system = (get-system-path)
            let report_file = (mktemp --suffix .txt)
            
            generate-report $old_system $new_system $report_file
            
            print $"🗒️  Update report generated at: ($report_file)"
            
            # Preview changes
            let changes = (open $report_file | lines | where ($it | str contains "→"))
            if ($changes | is-not-empty) {
                print "📦 Preview of changes:"
                print ($changes | first 10 | str join "\n")
                if ($changes | length) > 10 {
                    print $"...and (($changes | length) - 10) more."
                }
            }
        }

        # Sync flake.lock back to user config if it exists
        if ("/etc/nixos/flake.lock" | path exists) {
            print "🔐 Updating flake.lock in git repository..."
            if ($"($nix_config_dir)/flake.lock" | path exists) {
                ^sudo rm $"($nix_config_dir)/flake.lock"
            }
            ^sudo cp /etc/nixos/flake.lock $nix_config_dir
            ^sudo chown $env.USER $"($nix_config_dir)/flake.lock"
        }

        # Fix ownership in /etc/nixos
        ^sudo chown -R root:root /etc/nixos
        
        # Remove backup
        ^sudo rm -rf $backup_dir

        # 7. Git Operations
        if not $skip_git {
            cd $nix_config_dir
            print "🐙 Performing git operations..."
            ^git add .
            ^git commit -m $commit_msg
            ^git push
            print "✅ Changes committed and pushed."
        }

    } catch {
        print $"\n❌ Rebuild Failed! Check ($log_file) for details."
        restore-backup $backup_dir
        exit 1
    }
}