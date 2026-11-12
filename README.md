Greetings friends. This is my NixOS config and the explanation behind it. I utilized several main sources when crafting this. The first and most important was: https://github.com/sioodmy/dotfiles. The second is the NixOS options search, its tips, and skimming source code as needed.

Lets break down each section!

1. **desktop-envs:** This central folder holds the desktop environment configs, shared by both the NixOS and home-manager sides. Each desktop has two files:
   - **`default.nix`** — the home-manager side (packages, tweaks).
   - **`nixos.nix`** — the NixOS side (display manager, desktop manager, services).

     Currently contains two:

   - **`plasma`** — my daily driver. `nixos.nix` sets up Plasma 6 with SDDM (using a custom "monochrome" theme). `default.nix` imports `desktop-entries/` and has KDE-specific packages. The user's `plasma-manager.nix` dump (with their actual KDE config) lives in `home-manager/king/` and is conditionally imported only when `desktop = "plasma"`.
   - **`cosmic`** — a work-in-progress setup for the COSMIC desktop (System76's Rust-based desktop). It's intentionally minimal; it just gets COSMIC up and running via a `nixos-rebuild boot`.

     Each host in `hosts/` declares which desktop it uses (via the `desktop` field in `mkHost`). The wiring in `hosts/default.nix` pulls both sides from `desktop-envs/${desktop}/` — no per-host or per-user desktop directories needed. To add a new desktop, create a new subfolder with `default.nix` + `nixos.nix` and set `desktop` on the host.

2. **home-manager:** Here we have the shared + host-specific home-manager setups.
   - **`common/`** — everything that's shared across all users (shell, editor, terminal, apps, etc.).
   - **`king/`** — the host-specific home-manager config for my user (`zachary`), which imports `common`.
     Note: this will NOT enable the home-manager commands. You don't run `home-manager switch` to update home-manager — it's managed through `nixos-rebuild` instead. I built two near-identical PCs so I didn't need to delegate a separate section per host.
     **Zed round-trip:** the `conf-to-nix` binary (built from `modules/conf-to-nix/`, also available via `nix run .#conf-to-nix`) converts a JSON *or* TOML settings file into valid Nix. If you change a Zed setting in the editor, run the new JSON through it and update `common/zed-editor/default.nix` — otherwise the next `nixos-rebuild` will overwrite your change with the stale Nix (same deal as the plasma dump below). It takes a path argument, or — run bare — pops a file-picker dialog (kdialog) to select any `.json`/`.toml` file (auto-detecting the format if the extension is missing); with no GUI it falls back to a prompt, then to `~/.config/zed/settings.json`. The Zed desktop entry also injects my agenix `github_access_token` as `GITHUB_PERSONAL_ACCESS_TOKEN` on launch, and `EDITOR`/`VISUAL` are set to `zeditor`.

3. **hosts:** This defines the system(s) via a customized function `mkHost` in `hosts/default.nix`. Currently there is only **one** host defined: **`king`** (my PC, user `zachary`, desktop `cosmic`). Each host declares its `hostname`, `username`, and `desktop`, plus any overlays and extra modules. You can build with:
   - `sudo nixos-rebuild switch --flake .#king`
   - or install from scratch with `sudo nixos-install --flake .#king`
     The `?` (null defaults) in `mkHost` means that if a field like `desktop` is left as `null`, it defaults to what follows. The `hosts/king/` folder itself is split into sub-folders (ai, boot, docker, flatpak, gaming, hardware, network, packages, programs, secrets, services) so the per-host config stays organized. (There's also an additional SSH-authorized `queen` user for remote access, but it's not a separate host/flake target.)

4. **modules:** This is where my custom NixOS modules live. There are currently **six**:
   - **`nix-iso`** — generates a customizable NixOS installation ISO, so you can specify the keyboard layout, timezone/location, etc. before the ISO is built (saves fiddling with keyboard settings or a blue-light filter post-install).
   - **`conf-to-nix`** — a small Python tool (built via `buildPythonApplication`, also available via `nix run .#conf-to-nix`) that converts a JSON or TOML settings file (e.g. Zed's `settings.json`) into valid Nix syntax, preserving key order, and auto-detecting the format when the extension is missing. Installed as a system package (see the Zed round-trip note in section 2).
   - **`goose`** — self-maintained definitions for `goose-cli` (Rust) and `goose-desktop` (Electron) at v1.59.0, kept ahead of the nixpkgs versions so version bumps don't depend on nixpkgs. It builds both via `pkgs.callPackage` and installs them into `environment.systemPackages`. The files are `goose-cli.nix` and `goose-desktop.nix` in this module directory.
     *To bump to a new Goose release:*
     1. Bump `version` in `goose-cli.nix` (goose-desktop inherits it).
     2. Set `hash` and `cargoHash` (goose-cli.nix) and `pnpmDeps.hash` (goose-desktop.nix, only if `ui/pnpm-lock.yaml` changed) to `""`, build, and copy the "got: sha256-..." values.
     3. Build/verify with the real module:
         ```
         nix build --impure --expr '
           let nixpkgs = import (nixpkgs path from flake.lock) {
             system = "x86_64-linux";
             config.allowUnfree = true;
           };
           in nixpkgs.callPackage ./modules/goose/goose-desktop.nix {
             goose-cli = nixpkgs.callPackage ./modules/goose/goose-cli.nix { };
           }
         '
         ```
     Hash semantics on this nixpkgs: `fetchFromGitHub` uses fetchzip, so `hash` is the RECURSIVE hash of the unpacked tree (`nix hash path <dir>`), NOT the tarball sha256. `cargoHash` is the recursive hash of the vendored crates staging dir. Both "got:" values come from a failed build — just use them.
   - **`dwarftherapist`**, **`exiled-exchange`** (Exiled Exchange 2), and **`scalpel`** — these are [AppImage](https://appimage.org/) wrappers (`appimageTools.wrapType2`) for desktop apps that aren't in `nixpkgs`. They let me bundle a specific AppImage version as a proper system package.

5. **overlays:** This section is for overriding packages when something needs a build fix or a hardening patch. I currently use **two** overlays:
   - **`path-of-building.nix`** — adds build inputs (aws-lc, zstd) to `rusty-path-of-building`.
   - **`rust-app-deps.nix`** — adds shared Rust build dependencies for other apps.
     When things break or fail to build, I usually find an existing fix and add/adjust an overlay for it. (Note: `goose` was moved out of here into a module — see section 4.)

6. **secrets:** Secrets are handled with **age**. `secrets/secrets.nix` declares which public keys are allowed to decrypt each secret (e.g. `syncthing_pass.age` is decryptable by my user key). The encrypted `.age` files live alongside and are decrypted at build time. This follows the agenix-style age approach, and I now use **ragenix** (the Rust rewrite) as a flake input with its NixOS module enabled.

7. **system:** This is the main system config shared by **all** hosts (imported by every host in `hosts/default.nix`). It's split into sub-folders so it stays organized: `audio`, `environment`, `fonts`, `network`, `nix`, `packages`, `printer`, `programs`, `security`, and `services`. The parts that differ between machines live in `hosts/king/` instead.

8. **flake.nix & scripts:** `flake.nix` is intentionally minimal — it just wires up the inputs (nixpkgs [nixos-unstable], home-manager, plasma-manager, zen-browser, nix-index-database, nix-flatpak, NUR, globalprotect-openconnect, and ragenix) and delegates the heavy lifting to `hosts/default.nix` via `nixosConfigurations = import ./hosts {...}`. So it **does** work with the hosts — you build/run through `.#king`. The `globalprotect-openconnect` input provides a GlobalProtect VPN client (enabled as a system program), and `ragenix` handles the age secrets above.
   Each script in the repo root and what it does:
   1. **`rebuild.zsh`** — my rebuild script (a plain zsh script; migrated from the old xonsh version). It's the main way I apply changes. Workflow: it makes a safety backup of your current `/etc/nixos`, copies your repo's config into `/etc/nixos`, then runs `nixos-rebuild` (`boot`, `switch`, or `test`). If the rebuild fails it restores the backup. On success it syncs `flake.lock` back into the repo and optionally commits/pushes to git. Zsh aliases: `nrt` (test), `nrs` (switch), `nrb` (boot), `upflake` (runs `nix flake update`), and more.
   2. **`plasma-update.zsh`** — dumps your active Plasma 6 config with `plasma-manager --dump`, formats the contents into valid Nix, then overwrites `home-manager/king/plasma-manager.nix` with them. Run it via the `upplasma` alias. You need to do this whenever you change a Plasma setting, because the next `nixos-rebuild` would otherwise overwrite your plasma settings with the stale dump. Your settings won't immediately reflect the change, but will on your next reboot or log-out / log-in.

9. **hosts/king/ai:** My AI/agents setup. It sets `kernel.yama.ptrace_scope = 0` (necessary for game access permissions), and imports `agent_packages.nix` — a separate package file for agents to add packages they're missing to (verified in nixpkgs before adding, kept tidy). On top of that it adds:
   - **AI CLI tools:** `whichllm`, `huggingface-cli`, `llama-cpp-vulkan`, `git-xet`
   - **MCP server runners:** `nodejs_26`, `uv`
   - **MCP servers:** mcp-nixos, mcp-searxng, github-mcp-server, context7-mcp, playwright-mcp, firecrawl-mcp, codebase-memory-mcp, mcp-server-time
   - **Harness:** `goose-desktop`, `goose-cli` (provided by the `goose` module — see section 4)
   - **`llama-swap` service** (port 9931, firewall-open) — serves local llama.cpp models (Qwen, Ornith, Flint) from `/var/lib/llama-models`, running as user `zachary` with `video`/`render` group access for the Vulkan GPU.

I hope this helps. If you have any suggestions, comments, questions, please feel free to contact me on discord directly or in the NixOS discord channel. My username is zbeppers
