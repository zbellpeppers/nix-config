package main

import (
	"bufio"
	"flag"
	"fmt"
	"log"
	"os"
	"path/filepath"
	"strings"
	"time"

	"github.com/bitfield/script"
)

var (
	validCommands = []string{
		"switch", "boot", "test", "build", "dry-activate",
		"build-vm", "build-vm-with-bootloader", "build-image", "edit",
	}
	gitSkipCommands = []string{
		"test", "build", "dry-activate", "build-vm",
		"build-vm-with-bootloader", "build-image", "edit",
	}
)

func main() {
	flag.Parse()
	args := flag.Args()

	// Default to "switch" if no command provided
	command := "switch"
	var extraArgs []string

	if len(args) > 0 {
		command = args[0]
		extraArgs = args[1:]
	}

	// Validate command
	if !contains(validCommands, command) {
		log.Fatalf("Invalid command: '%s'. Valid commands are: %v", command, validCommands)
	}

	// Git preface - MOVED TO THE TOP
	skipGit := contains(gitSkipCommands, command)
	var commitMsg string

	if !skipGit {
		fmt.Println("Enter a commit message (or press Enter for default):")
		reader := bufio.NewReader(os.Stdin)
		input, _ := reader.ReadString('\n')
		commitMsg = strings.TrimSpace(input)

		if commitMsg == "" {
			timestamp := time.Now().Format("20060102-150405")
			commitMsg = fmt.Sprintf("nixos - build #%s", timestamp)
		}
		fmt.Printf("Commit message: %s\n", commitMsg)
	} else {
		fmt.Printf("Command '%s' detected. Skipping git operations.\n", command)
	}

	// Setup logging
	home := os.Getenv("HOME")
	logDir := filepath.Join(home, ".cache", "nixos-rebuild-logs")
	if err := os.MkdirAll(logDir, 0o755); err != nil {
		log.Fatalf("Failed to create log directory: %v", err)
	}

	timestamp := time.Now().Format("20060102-150405")
	logFile := filepath.Join(logDir, fmt.Sprintf("rebuild-%s.log", timestamp))
	fmt.Printf("📝 Logging to: %s\n", logFile)

	// Capture current system state
	fmt.Println("📸 Capturing current system state...")
	oldSystem := getSystemPath()

	// Create backup
	backupDir, err := os.MkdirTemp("", "nixos-backup-*")
	if err != nil {
		log.Fatalf("Failed to create backup directory: %v", err)
	}
	fmt.Printf("📦 Creating backup of /etc/nixos in %s...\n", backupDir)

	_, err = script.Exec("sudo cp -r /etc/nixos " + backupDir).Stdout()
	if err != nil {
		log.Fatalf("Failed to create backup: %v", err)
	}

	startTime := time.Now()
	nixConfigDir := filepath.Join(home, "nix-config")

	// Sync files
	fmt.Println("🔄 Syncing files from ~/nix-config to /etc/nixos...")
	_, err = script.Exec(fmt.Sprintf("sudo rsync -a --delete --exclude=.git %s/ /etc/nixos/", nixConfigDir)).Stdout()
	if err != nil {
		fmt.Printf("\n❌ Critical Failure during sync!\n")
		if !skipGit && commitMsg != "" {
			fmt.Printf("\n📋 Your commit message was:\n%s\n", commitMsg)
		}
		restoreBackup(backupDir)
		os.Exit(1)
	}

	// Main rebuild with Tee for real-time output AND logging
	fmt.Printf("🚀 Starting NixOS rebuild: %s %s\n", command, strings.Join(extraArgs, " "))

	rebuildCmd := fmt.Sprintf("sudo nixos-rebuild %s %s", command, strings.Join(extraArgs, " "))

	// Change to /etc/nixos for the rebuild
	if err := os.Chdir("/etc/nixos"); err != nil {
		log.Fatalf("Failed to change directory: %v", err)
	}

	// Execute with Tee: displays in terminal AND writes to log
	_, err = script.Exec(rebuildCmd).Tee().WriteFile(logFile)
	if err != nil {
		fmt.Printf("\n❌ Critical Failure! Check %s for details.\n", logFile)
		if !skipGit && commitMsg != "" {
			fmt.Printf("\n📋 Your commit message was:\n%s\n", commitMsg)
		}
		restoreBackup(backupDir)
		os.Exit(1)
	}

	// Success handling
	duration := time.Since(startTime)
	fmt.Printf("\n✅ NixOS rebuild completed successfully in %v!\n", duration)

	// Generate report for applicable commands
	if contains([]string{"switch", "boot", "test"}, command) {
		newSystem := getSystemPath()
		reportFile := filepath.Join(os.TempDir(), fmt.Sprintf("nixos-report-%s.txt", timestamp))

		generateReport(oldSystem, newSystem, reportFile)
		fmt.Printf("🗒️  Update report generated at: %s\n", reportFile)

		// Preview changes
		changes, _ := script.File(reportFile).Match("→").Slice()
		if len(changes) > 0 {
			fmt.Println("📦 Preview of changes:")
			for i, change := range changes {
				if i >= 10 {
					break
				}
				fmt.Println(change)
			}
		}
	}

	// Cleanup
	_, _ = script.Exec("sudo chown -R root:root /etc/nixos").Stdout()
	_, err = script.Exec(fmt.Sprintf("sudo rm -rf %s", backupDir)).Stdout()
	if err != nil {
		fmt.Printf("⚠️  Warning: Failed to remove backup directory: %v\n", err)
	}

	// Git operations - simplified
	if !skipGit {
		if err := os.Chdir(nixConfigDir); err != nil {
			fmt.Printf("⚠️  Warning: Failed to change to nix-config directory: %v\n", err)
			return
		}

		fmt.Println("🐙 Performing git operations...")

		_, err1 := script.Exec("git add .").Stdout()

		// Simple shell quoting - wrap in single quotes and escape any single quotes
		quotedMsg := "'" + strings.ReplaceAll(commitMsg, "'", `'\''`) + "'"
		_, err2 := script.Exec(fmt.Sprintf("git commit -m %s", quotedMsg)).Stdout()
		_, err3 := script.Exec("git push").Stdout()

		if err1 != nil || err2 != nil || err3 != nil {
			fmt.Println("⚠️  Git operation didn't finish cleanly (likely nothing to commit).")
		} else {
			fmt.Println("✅ Changes committed and pushed.")
		}
	}
}

func getSystemPath() string {
	path, err := script.Exec("realpath /run/current-system").String()
	if err != nil {
		return ""
	}
	return strings.TrimSpace(path)
}

func generateReport(oldSys, newSys, reportPath string) {
	if oldSys == "" || newSys == "" {
		_ = os.WriteFile(reportPath, []byte("No system comparison available"), 0o644)
		return
	}

	header := fmt.Sprintf(`NixOS System Update Report
=========================
Date: %s
Old system: %s
New system: %s

Package Changes:
---------------
`, time.Now().Format(time.RFC3339), oldSys, newSys)

	diffOutput, err := script.Exec(fmt.Sprintf("nix store diff-closures %s %s", oldSys, newSys)).String()
	if err != nil {
		diffOutput = fmt.Sprintf("Error generating diff: %v", err)
	}

	content := diffOutput
	if !strings.Contains(diffOutput, "→") {
		content = "No package changes detected."
	}

	_ = os.WriteFile(reportPath, []byte(header+content), 0o644)
}

func restoreBackup(backupPath string) {
	fmt.Printf("⚠️  Restoring backup from %s...\n", backupPath)
	backupSource := filepath.Join(backupPath, "nixos/")

	if _, err := os.Stat(backupSource); err == nil {
		_, err := script.Exec(fmt.Sprintf("sudo rsync -a --delete %s /etc/nixos/", backupSource)).Stdout()
		if err != nil {
			fmt.Println("❌ FATAL: Failed to restore backup via rsync.")
			fmt.Printf("   Your backup is still located at: %s\n", backupPath)
			fmt.Println("   You may need to restore manually.")
		} else {
			fmt.Println("✅ Backup restored successfully.")
		}
	} else {
		fmt.Printf("❌ CRITICAL: Backup source not found at %s\n", backupSource)
	}
}

func contains(slice []string, item string) bool {
	for _, s := range slice {
		if s == item {
			return true
		}
	}
	return false
}
