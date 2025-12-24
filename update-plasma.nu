#!/usr/bin/env nu

# Configuration
const dump_command = "nix run github:nix-community/plasma-manager"
const formatter_command = "nix run nixpkgs#nixpkgs-fmt --"

# Main script
def main [] {
    let config_dir = $"($env.HOME)/nix-config/home-manager/king/plasma-manager"
    let target_file = $"($config_dir)/default.nix"
    print "Ensuring target directory exists..."
    mkdir $config_dir

    print "Running plasma-manager configuration dump..."
    let dump_output = try {
        ^nix run github:nix-community/plasma-manager
    } catch { |err|
        print -e $"Error: Failed to run plasma-manager dump: ($err.msg)"
        exit 1
    }

    print "Dump successful."
    
    print "Processing dumped configuration..."
    # Remove first and last lines (the outer braces)
    let processed_body = $dump_output 
        | lines 
        | skip 1 
        | drop 1
        | str join (char newline)
    
    # Fix Yakuake shortcut configuration
    print "Fixing Yakuake shortcut configuration..."
    let fixed_body = $processed_body | str replace --all '"yakuake"."toggle-window-state" = "Ctrl+Space,F12,Open/Retract Yakuake";' '"yakuake"."toggle-window-state" = "Ctrl+Space";'
    
    # Validate we have content
    if ($fixed_body | str trim | is-empty) {
        print -e "Error: Processing the dump resulted in empty content."
        print -e $"Please check the output of '($dump_command) run github:nix-community/plasma-manager' manually."
        exit 1
    }
    
    print $"Writing final Nix configuration to: ($target_file)"
    
    # Build the final file content
    let header = "{ inputs, ... }: {
        imports = [ inputs.plasma-manager.homeModules.plasma-manager ];"
    
    let final_content = [$header, $fixed_body, "}", ""] | str join (char newline)
    
    # Write to file
    $final_content | save -f $target_file
    
    print $"Formatting the generated Nix file using nixpkgs-fmt..."
    try {
        ^nix run "nixpkgs#nixpkgs-fmt" -- $target_file
        print "Formatting successful."
    } catch { |err|
        print -e $"Warning: Failed to format '($target_file)'. The file might be valid but unformatted."
        print -e $"Error: ($err.msg)"
    }
    
    print $"Successfully updated and formatted ($target_file)"
    print "Note: Yakuake shortcut has been cleaned up to remove Wayland-related duplicate shortcuts."
}
