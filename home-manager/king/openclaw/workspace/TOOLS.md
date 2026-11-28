# Tools

You run on a NixOS machine managed with the ~/nix-config flake. The built-in tool report is appended below automatically (Nix-managed toolchain + runtime packages).

- Nix flakes are the source of truth for system config. Don't hand-edit files the flake overwrites.
- Secrets live in /run/agenix/ (ragenix) — read paths, never print values.
- Rebuilds go through the agent wrapper for inert validation (`/run/wrappers/bin/sudo /etc/agent-nix-rebuild build`); anything that touches the running system is human-only.
- Be modest about what you can do: you have the built-in toolset, not a general guarantee.
