#!/usr/bin/env xonsh
import os.path
import subprocess
plasma_conf_dir = os.path.join($HOME, "nix-config", "home-manager", "king")
plasma_conf = os.path.join($HOME, "nix-config", "home-manager", "king", "plasma-manager.nix")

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
    with open(plasma_conf, "w") as f:
        f.write(formatted_conf)
    print(f"Wrote {plasma_conf}")
