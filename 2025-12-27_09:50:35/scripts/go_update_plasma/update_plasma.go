package main

import (
	"fmt"
	"os"
	"path/filepath"
	"strings"

	"github.com/bitfield/script"
)

const (
	dumpCommand      = "nix run github:nix-community/plasma-manager"
	formatterCommand = "nix run nixpkgs#nixpkgs-fmt --"
)

func main() {
	home := os.Getenv("HOME")
	configDir := filepath.Join(home, "nix-config", "home-manager", "king", "plasma-manager")
	targetFile := filepath.Join(configDir, "default.nix")

	fmt.Println("Ensuring target directory exists...")
	if err := os.MkdirAll(configDir, 0o755); err != nil {
		fmt.Printf("Error: Failed to create directory: %v\n", err)
		os.Exit(1)
	}

	fmt.Println("Running plasma-manager configuration dump...")
	dumpOutput, err := script.Exec(dumpCommand).String()
	if err != nil {
		fmt.Printf("Error: Failed to run plasma-manager dump: %v\n", err)
		os.Exit(1)
	}

	fmt.Println("Dump successful.")
	fmt.Println("Processing dumped configuration...")

	lines, err := script.Echo(dumpOutput).Slice()
	if err != nil || len(lines) < 2 {
		fmt.Println("Error: Dump output is too short or invalid.")
		os.Exit(1)
	}

	// Find the first line that is just an opening brace
	startIdx := 0
	for i, line := range lines {
		if strings.TrimSpace(line) == "{" {
			startIdx = i + 1 // Skip this line
			break
		}
	}

	// Find the last line that is just a closing brace
	endIdx := len(lines)
	for i := len(lines) - 1; i >= 0; i-- {
		if strings.TrimSpace(lines[i]) == "}" {
			endIdx = i // Don't include this line
			break
		}
	}

	processedLines := lines[startIdx:endIdx]
	processedBody := strings.Join(processedLines, "\n")

	// Fix Yakuake shortcut configuration
	fmt.Println("Fixing Yakuake shortcut configuration...")
	fixedBody := strings.ReplaceAll(
		processedBody,
		`"yakuake"."toggle-window-state" = "Ctrl+Space,F12,Open/Retract Yakuake";`,
		`"yakuake"."toggle-window-state" = "Ctrl+Space";`,
	)

	// Validate we have content
	if strings.TrimSpace(fixedBody) == "" {
		fmt.Println("Error: Processing the dump resulted in empty content.")
		fmt.Printf("Please check the output of '%s' manually.\n", dumpCommand)
		os.Exit(1)
	}

	fmt.Printf("Writing final Nix configuration to: %s\n", targetFile)

	// Build the final file content
	header := `{ inputs, ... }: {
  imports = [ inputs.plasma-manager.homeModules.plasma-manager ];`

	finalContent := strings.Join([]string{header, fixedBody, "}", ""}, "\n")

	// Write to file
	if err := os.WriteFile(targetFile, []byte(finalContent), 0o644); err != nil {
		fmt.Printf("Error: Failed to write file: %v\n", err)
		os.Exit(1)
	}

	fmt.Println("Formatting the generated Nix file using nixpkgs-fmt...")
	_, err = script.Exec(fmt.Sprintf("nix run nixpkgs#nixpkgs-fmt -- %s", targetFile)).Stdout()
	if err != nil {
		fmt.Printf("Warning: Failed to format '%s'. The file might be valid but unformatted.\n", targetFile)
		fmt.Printf("Error: %v\n", err)
	} else {
		fmt.Println("Formatting successful.")
	}

	fmt.Printf("Successfully updated and formatted %s\n", targetFile)
	fmt.Println("Note: Yakuake shortcut has been cleaned up to remove Wayland-related duplicate shortcuts.")
}
