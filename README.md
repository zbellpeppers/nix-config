Greetings friends. This is my NixOS config and the explanation behind it. I utilized several main sources when crafting this. The first and most important was: https://github.com/sioodmy/dotfiles. The second is the NixOS options search, its tips, and skimming source code as needed.

Lets break down each section!

1. **desktop-envs:** This central folder holds the desktop environment configs, shared by both the NixOS and home-manager sides. Each desktop has two files:
   - **`home.nix`** — the home-manager side (packages, tweaks).
   - **`host.nix`** — the NixOS side (display manager, desktop manager, services).

     Currently contains two:

   - **`cosmic`** — my daily driver. The COSMIC desktop (System76's Rust-based desktop), wired up via `host.nix`/`home.nix`.
   - **`plasma`** — my former daily driver, kept around so I can switch back. It still uses the older `default.nix` (home-manager) + `nixos.nix` (NixOS, Plasma 6 with SDDM and a custom "monochrome" theme) file names, and `default.nix` imports `desktop-entries/` plus the KDE-specific packages. The user's `plasma-manager.nix` dump (with my actual KDE config) lives in `home-manager/king/plasma/` and is conditionally imported only when `desktop = "plasma"`.

     Each host in `hosts/` declares which desktop it uses (via the `desktop` field in `mkHost`). The wiring in `hosts/default.nix` pulls both sides from `desktop-envs/${desktop}/` — no per-host or per-user desktop directories needed. To add a new desktop, create a new subfolder with `home.nix` + `host.nix` and set `desktop` on the host.

2. **home-manager:** Here we have the shared + host-specific home-manager setups.
   - **`common/`** — everything that's shared across all users (shell, editor, terminal, apps, etc.), organized under `common/configs/` (alacritty, helix, starship, xonsh, yazi, zed, zellij).
   - **`king/`** — the host-specific home-manager config for my user (`zachary`), which imports `common`, plus `git`, `mcp.nix`, `pi`, `pi-web`, and — only when `desktop = "plasma"` — the `plasma/` folder.
     Note: this will NOT enable the home-manager commands. You don't run `home-manager switch` to update home-manager — it's managed through `nixos-rebuild` instead. I built two near-identical PCs so I didn't need to delegate a separate section per host.
     **Zed round-trip:** the `conf-to-nix` binary (built from `modules/conf-to-nix/`, installed as a system package) converts a JSON _or_ TOML settings file into valid Nix. If you change a Zed setting in the editor, run the new JSON through it and update `common/configs/zed/default.nix` — otherwise the next `nixos-rebuild` will overwrite your change with the stale Nix (same deal as the plasma dump below). It takes a path argument, or — run bare — pops a file-picker dialog (kdialog) to select any `.json`/`.toml` file (auto-detecting the format if the extension is missing); with no GUI it falls back to a prompt, then to `~/.config/zed/settings.json`. The Zed desktop entry also injects my agenix `github_access_token` as `GITHUB_PERSONAL_ACCESS_TOKEN` on launch, and `EDITOR`/`VISUAL` are set to `zeditor`.

3. **hosts:** This defines the system(s) via a customized function `mkHost` in `hosts/default.nix`. Currently there is only **one** host defined: **`king`** (my PC, user `zachary`, desktop `cosmic`). Each host declares its `hostname`, `username`, and `desktop`, plus any overlays and extra modules. You can build with:
   - `sudo nixos-rebuild switch --flake .#king`
   - or install from scratch with `sudo nixos-install --flake .#king`
     The `?` (null defaults) in `mkHost` means that if a field like `desktop` is left as `null`, it defaults to what follows. The `hosts/king/` folder itself is split into sub-folders (ai, boot, docker, environment, flatpak, gaming, hardware, network, packages, programs, secrets, services) so the per-host config stays organized. (There's also an additional SSH-authorized `queen` user for remote access, but it's not a separate host/flake target.)

4. **modules:** This is where my custom NixOS modules and self-maintained packages live. There are currently **seven**:
   - **`conf-to-nix`** — a small Python tool (built via `buildPythonApplication`) that converts a JSON or TOML settings file (e.g. Zed's `settings.json`) into valid Nix syntax, preserving key order, and auto-detecting the format when the extension is missing. Installed as a system package (see the Zed round-trip note in section 2).
   - **`drm-colortemp`** — a NixOS module + derivation for [drm-colortemp](https://github.com/jjo/drm-colortemp), DRM color temperature for COSMIC. COSMIC doesn't implement `wlr-gamma-control-unstable-v1`, so the daemon watches for VT switches (when the compositor briefly releases DRM master) and re-applies the gamma LUT, keeping a fixed warm temperature persistent across Wayland sessions. Config is written via `environment.etc` and the daemon picks up changes live on `nixos-rebuild switch`.
   - **`exiled-exchange`** (Exiled Exchange 2) and **`scalpel`** — [AppImage](https://appimage.org/) wrappers (`appimageTools.wrapType2`) for desktop apps that aren't in `nixpkgs`. They let me bundle a specific AppImage version as a proper system package.
   - **`pi-web`** — the [pi-web](https://github.com/agegr/pi-web) web UI for the Pi coding agent, built from the published npm tarball (which already ships the prebuilt `.next/` app, so only runtime dependencies are fetched). Exposed standalone as `nix build .#packages.x86_64-linux.pi-web`.
   - **`xonsh-lsp`** — a self-maintained xonsh language server. Exposed standalone as `nix build .#packages.x86_64-linux.xonsh-lsp`.
   - **`zed-xonsh`** — my local Zed extension: the tree-sitter xonsh grammar compiled to wasm via nix-zed-extensions (needs `pkgs` with the zed-extensions overlay, which the zed-extensions flake's legacyPackages deliberately doesn't carry). Exposed standalone as `nix build .#packages.x86_64-linux.zed-xonsh`.
     (Earlier modules `goose` and `dwarftherapist` were moved to `archive/` when those tools left the system.)

5. **overlays:** This section is for overriding packages when something needs a build fix or a hardening patch. I currently use **one** overlay:
   - **`rust-app-deps.nix`** — adds shared Rust build dependencies for other apps (this also absorbed `path-of-building.nix`, which merged in with the rust dependency fixes).
     When things break or fail to build, I usually find an existing fix and add/adjust an overlay for it.

6. **secrets:** Secrets are handled with **age**. `secrets/secrets.nix` declares which public keys are allowed to decrypt each secret (e.g. `github_access_token.age` and the `radiance_*` secrets are decryptable by my user key and the king system key). The encrypted `.age` files live alongside and are decrypted at build time. This follows the agenix-style age approach, and I use **ragenix** (the Rust rewrite) as a flake input with its NixOS module enabled.

7. **system:** This is the main system config shared by **all** hosts (imported by every host in `hosts/default.nix`). It's split into sub-folders so it stays organized: `audio`, `fonts`, `network`, `nix`, `packages`, `printer`, `programs`, `security`, and `services`. The parts that differ between machines live in `hosts/king/` instead.

8. **flake.nix & scripts:** `flake.nix` is intentionally minimal — it just wires up the inputs (nixpkgs [nixos-unstable], home-manager, plasma-manager, zen-browser, nix-flatpak, NUR, globalprotect-openconnect, ragenix, nixos-update-notifier, zed-extensions) and delegates the heavy lifting to `hosts/default.nix` via `nixosConfigurations = import ./hosts {...}`, plus the standalone packages from section 4. So it **does** work with the hosts — you build/run through `.#king`. The `globalprotect-openconnect` input provides a GlobalProtect VPN client (enabled as a system program), `ragenix` handles the age secrets above, and `xonsh` (nixpkgs) provides my unified shell (`programs.xonsh` on the system side, configs under `home-manager/common/configs/xonsh/` on the home side).
   Each script in the repo root and what it does:
   1. **`rebuild.xsh`** — my rebuild script (a plain xonsh script). It's the main way I apply changes. Workflow: it makes a safety backup of your current `/etc/nixos`, copies your repo's config into `/etc/nixos`, then runs `nixos-rebuild` (`boot`, `switch`, `test`, and the `dry-*` variants) with `--log-format bar-with-logs` so build output streams live. If the rebuild fails it restores the backup. On success it syncs `flake.lock` back into the repo and optionally commits/pushes to git. Xonsh aliases: `nrs` (switch), `nrb` (boot), `nrt` (test), `nrbd` (dry-build), `nrba` (dry-activate), `nrbr` (dry-run), and `upflake` (runs `nix flake update`).
   2. **`plasma-update.sh`** — dumps your active Plasma 6 config with `plasma-manager`, formats the contents into valid Nix (via nixfmt), then overwrites `home-manager/king/plasma/plasma-manager.nix` with them. Run it via the `upplasma` alias. You need to do this whenever you change a Plasma setting, because the next `nixos-rebuild` would otherwise overwrite your plasma settings with the stale dump. Your settings won't immediately reflect the change, but will on your next reboot or log-out / log-in.
   3. **`agent-nix-rebuild.xsh`** — the rebuild entry point for AI agents. Installed as the `/etc/agent-nix-rebuild` wrapper with a dedicated NOPASSWD sudoers rule; it only accepts `build`, `dry-build`, `test`, and `dry-activate` (no `switch`/`boot`). Rootless it does a plain `nix build` of the system toplevel; with sudo it runs `nixos-rebuild --flake ~/nix-config`. It never touches /etc/nixos or git history.

9. **hosts/king/ai:** My AI/agents setup. It sets `kernel.yama.ptrace_scope = 0` (necessary for game access permissions), and imports `agent_packages.nix` — a separate package file for agents to add packages they're missing to (verified in nixpkgs before adding, kept tidy). On top of that it adds:
   - **AI CLI tools:** `whichllm`, `huggingface-cli`, `git-xet`
   - **MCP server runners:** `nodejs_26`, `uv`
   - **MCP servers:** mcp-nixos, mcp-searxng, github-mcp-server, context7-mcp, mcp-server-time, fff-mcp, mcp-server-git, mcp-server-fetch
   - **`radiance`** — my local vLLM inference engine, running as a systemd-managed docker container (`docker-radiance.service`) via `virtualisation.oci-containers`. It serves the model fleet defined in `hosts/king/ai/radiance/rad_fleet.yaml` (chat templates alongside) on `127.0.0.1:8000` with host networking, talks to the ROCm GPU via `/dev/kfd` + `/dev/dri` device passthrough, mounts models read-only from `/var/lib/ai-models`, and gets its API key through the `radiance_oci_env` age secret (never on the CLI). `seccomp=unconfined` because dockerd's default profile refuses the `io_uring` and NUMA calls the ROCm runtime needs.

I hope this helps. If you have any suggestions, comments, questions, please feel free to contact me on discord directly or in the NixOS discord channel. My username is zbeppers
