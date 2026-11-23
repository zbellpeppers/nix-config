# TOOLS.md

Notes about this host's tools. (nix-openclaw appends the Nix-managed tool
inventory below this text.)

- `$EDITOR` is helix (`hx`). The human lives in xonsh + yazi + zellij, but the
  login shell is bash.
- `nix` is the only package manager. One-offs: `nix run nixpkgs#<pkg>` or
  `nix shell nixpkgs#<pkg> -c <cmd>`.
- Docker (rootful) runs the homelab: radiance (LLM gateway, :8000),
  open-webui, immich, scriberr, portainer.
- `~/nix-config/rebuild.bash` rebuilds the whole NixOS system; it prompts for
  a git commit message on success.
- LLM: Radiance gateway `http://127.0.0.1:8000/v1`, model id `radiance`
  (Qwen 3.8 27B). API key arrives as `RADIANCE_API_KEY`.
