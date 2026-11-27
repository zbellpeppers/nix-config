# TOOLS

Notes on using tools on this machine. (The Nix-provisioned tool inventory is appended below automatically.)

- Prefer the dedicated CLI for a job over shelling out ad hoc.
- For secrets, read them from their `/run/agenix/<name>` path at the point of use — don't echo the value.
- Nix changes: edit the `nix-config` flake, then `./rebuild.sh` (human-only for `switch`/`boot`). The agent uses `sudo /etc/openclaw-rebuild test|build|dry-build|dry-activate` instead.
