# nix-config repo (~/nix-config)

Personal flake monorepo: see `INDEX.md` for structure — one line per file.

- **Load skill `nix-config` before editing the repo** (layout, conventions, secrets, rebuild entrypoints); skill `nix-agent` for verification + rebuild + sudo rules.
- Shell: **nushell is king's unified shell** — interactive/terminal (foot → zellij → nu; HM config `home-manager/common/configs/nushell/`) and scripting (`rebuild.nu`, repo + one-off scripts are `.nu`; writing them: skill `shell-scripting`). Login shells are `pkgs.bash`. Don't introduce fish.
- Secrets via ragenix at `/run/agenix/`; never print secret contents into the transcript.
- **INDEX.md is the map**: adding/moving/renaming/deleting ANY FILES within this config → update the one-line-per-file entries in the same change, before committing.

# git

- **Commits:** the commit flow authorizes staging the relevant files, committing, and pushing. New files: `git add -N` (flake imports need them tracked); deletions: `git rm`.
