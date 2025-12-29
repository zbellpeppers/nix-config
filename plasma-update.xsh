#!/usr/bin/env nix-shell
#!nix-shell -i xonsh -p xonsh
import os.path
import subprocess
plasma_conf_dir = os.path.join($HOME, "nix-config", "home-manager", "king", "plasma-manager")
plasma_conf = os.path.join($HOME, "nix-config", "home-manager", "king", "plasma-manager", "default.nix")

if __name__ == "__main__":
    print("Dumping plasma configuration file")
    dumped_conf = subprocess.run(
        ["nix", "run", "github:nix-community/plasma-manager"], 
        capture_output=True, 
        text=True
    )
    dumped_conf = dumped_conf.stdout.strip().strip("{")
    # print(repr(dumped_conf))

    header = """{ inputs, ... }: {
  imports = [ inputs.plasma-manager.homeModules.plasma-manager ];"""

    formatted_conf = ''.join([header, dumped_conf])
    echo @(formatted_conf) > @(plasma_conf)
# if __name__ == "__main__":
#     print("--- DEBUG START ---")
    
#     # Run the command and explicitly capture stdout
#     result = subprocess.run(
#         ["nix", "run", "github:nix-community/plasma-manager"], 
#         capture_output=True, 
#         text=True
#     )
    
#     print(f"STDOUT Length: {len(result.stdout)}")
#     print(f"STDERR Length: {len(result.stderr)}")
    
#     if len(result.stdout) > 0:
#         print("First 10 chars of STDOUT:", repr(result.stdout[:10]))
        
#         # Now try the slice
#         sliced = result.stdout.strip()[1:-1]
#         print("Sliced output start:", repr(sliced[:10]))
#     else:
#         print("STDOUT IS EMPTY! The output you see is likely STDERR.")
#         print("First 10 chars of STDERR:", repr(result.stderr[:10]))

#     print("--- DEBUG END ---")
