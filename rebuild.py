#! /usr/bin/env nix-shell
#! nix-shell -i python3 -p python3 rsync git

import os
import sys
import argparse
import subprocess
import pty
import datetime
import shutil
import glob
from pathlib import Path

# Configuration
VALID_COMMANDS = [
    "switch", "boot", "test", "build", "dry-activate",
    "build-vm", "build-vm-with-bootloader", "build-image", "edit"
]

GIT_SKIP_COMMANDS = [
    "test", "build", "dry-activate", "build-vm",
    "build-vm-with-bootloader", "build-image", "edit"
]

def get_system_path():
    """Returns the real path of the current system or empty string."""
    try:
        return os.path.realpath("/run/current-system")
    except OSError:
        return ""

def generate_report(old_sys, new_sys, report_path):
    """Compares two system closures and writes a report."""
    if not old_sys or not new_sys:
        with open(report_path, 'w') as f:
            f.write("No system comparison available")
        return

    header = (
        f"NixOS System Update Report\n=========================\n"
        f"Date: {datetime.datetime.now()}\n"
        f"Old system: {old_sys}\n"
        f"New system: {new_sys}\n\n"
        f"Package Changes:\n---------------\n"
    )

    # Capture nix store diff output
    try:
        # We use subprocess.run here because we want to capture the output string silently
        result = subprocess.run(
            ["nix", "store", "diff-closures", old_sys, new_sys],
            capture_output=True,
            text=True
        )
        diff_output = result.stdout
    except Exception as e:
        diff_output = f"Error generating diff: {e}"

    content = diff_output if "→" in diff_output else "No package changes detected."
    
    with open(report_path, 'w') as f:
        f.write(header + content)

def restore_backup(backup_path):
    """Restores the /etc/nixos backup."""
    print(f"⚠️  Restoring backup from {backup_path}...")
    backup_source = os.path.join(backup_path, "nixos/")
    
    if os.path.exists(backup_source):
        try:
            subprocess.run(["sudo", "rsync", "-a", "--delete", backup_source, "/etc/nixos/"], check=True)
            print("✅ Backup restored successfully.")
        except subprocess.CalledProcessError:
            print("❌ FATAL: Failed to restore backup via rsync.")
            print(f"   Your backup is still located at: {backup_path}")
            print("   You may need to restore manually.")
    else:
        print(f"❌ CRITICAL: Backup source not found at {backup_source}")

def run_with_logging(cmd, log_file):
    """
    Runs a command in a PTY (preserving colors) and logs output to a file.
    This replaces the 'tee' or 'script' functionality.
    """
    with open(log_file, 'wb') as f:
        def read(fd):
            data = os.read(fd, 1024)
            f.write(data)  # Write raw bytes to log
            f.flush()
            return data

        # pty.spawn returns the exit code of the process
        return pty.spawn(cmd, read)

def main():
    parser = argparse.ArgumentParser(description="NixOS Rebuild Helper")
    parser.add_argument("command", choices=VALID_COMMANDS, nargs='?', default="switch", help="NixOS rebuild command")
    parser.add_argument("args", nargs=argparse.REMAINDER, help="Additional arguments for nixos-rebuild")
    args = parser.parse_args()

    command = args.command
    extra_args = args.args

    # Setup Logging
    home = os.environ.get("HOME")
    log_dir = os.path.join(home, ".cache", "nixos-rebuild-logs")
    os.makedirs(log_dir, exist_ok=True)
    
    timestamp = datetime.datetime.now().strftime("%Y%m%d-%H%M%S")
    log_file = os.path.join(log_dir, f"rebuild-{timestamp}.log")
    print(f"📝 Logging to: {log_file}")

    # Git Preface
    skip_git = command in GIT_SKIP_COMMANDS
    commit_msg = ""
    
    if not skip_git:
        print("Enter a commit message (or press Enter for default):")
        try:
            commit_msg = input()
        except EOFError:
            commit_msg = ""
            
        if not commit_msg:
            commit_msg = f"nixos - build #{timestamp}"
    else:
        print(f"Command '{command}' detected. Skipping git operations.")

    print("📸 Capturing current system state...")
    old_system = get_system_path()
    
    # Create Backup
    # python's tempfile module creates secure temp dirs
    import tempfile
    backup_dir = tempfile.mkdtemp()
    print(f"📦 Creating backup of /etc/nixos in {backup_dir}...")
    subprocess.run(["sudo", "cp", "-r", "/etc/nixos", backup_dir], check=True)

    start_time = datetime.datetime.now()
    nix_config_dir = os.path.join(home, "nix-config")

    try:
        print("🔄 Syncing files from ~/nix-config to /etc/nixos...")
        subprocess.run([
            "sudo", "rsync", "-a", "--delete", "--exclude=.git",
            f"{nix_config_dir}/", "/etc/nixos/"
        ], check=True)

        # Main Rebuild
        print(f"🚀 Starting NixOS rebuild: {command} {' '.join(extra_args)}")
        
        # Change directory context for the subprocess
        os.chdir("/etc/nixos")
        
        rebuild_cmd = ["sudo", "nixos-rebuild", command] + extra_args
        
        # Execute with PTY and Logging
        exit_code = run_with_logging(rebuild_cmd, log_file)

        if exit_code != 0:
            raise subprocess.CalledProcessError(exit_code, rebuild_cmd)

        # Success Handling
        end_time = datetime.datetime.now()
        duration = end_time - start_time
        print(f"\n✅ NixOS rebuild completed successfully in {duration}!")

        if command in ["switch", "boot", "test"]:
            new_system = get_system_path()
            
            # Create a temp file for the report
            with tempfile.NamedTemporaryFile(mode='w', suffix='.txt', delete=False) as tf:
                report_file = tf.name

            generate_report(old_system, new_system, report_file)
            print(f"🗒️  Update report generated at: {report_file}")

            # Read report to find changes
            with open(report_file, 'r') as f:
                lines = f.readlines()
                changes = [line.strip() for line in lines if "→" in line]
                
            if changes:
                print("📦 Preview of changes:")
                print("\n".join(changes[:10]))

        # Cleanup
        subprocess.run(["sudo", "chown", "-R", "root:root", "/etc/nixos"])
        if os.path.exists(backup_dir):
            subprocess.run(["sudo", "rm", "-rf", backup_dir])

        if not skip_git:
            os.chdir(nix_config_dir)
            print("🐙 Performing git operations...")
            try:
                subprocess.run(["git", "add", "."], check=True)
                subprocess.run(["git", "commit", "-m", commit_msg], check=True)
                subprocess.run(["git", "push"], check=True)
                print("✅ Changes committed and pushed.")
            except subprocess.CalledProcessError:
                print("⚠️  Git operation didn't finish cleanly (likely nothing to commit).")

    except (subprocess.CalledProcessError, Exception) as e:
        print(f"\n❌ Critical Failure! Check {log_file} for details.")
        restore_backup(backup_dir)
        sys.exit(1)

if __name__ == "__main__":
    main()
