Greetings friends. This is my NixOS config and the explanation behind it. I utilized several main sources when crafting this. The first and most important was: https://github.com/sioodmy/dotfiles. The second is the NixOS options search, its tips, and skimming source code as needed.

Lets break down each section!

1. **desktop-envs:** This folder holds the various desktop environments. It currently contains two:
   - **`plasma`** — my daily driver. This sets up Plasma 6 with SDDM (using a custom "monochrome" theme) and gets the desktop fully running.
   - **`cosmic`** — a work-in-progress setup for the COSMIC desktop (System76's Rust-based desktop). It's intentionally minimal; it just gets COSMIC up and running via a `nixos-rebuild boot`.
     Each host in `hosts/` declares which desktop it uses (via the `desktop` field in `mkHost`). Note there is no GNOME/pantheon/elementary config here anymore — it's just plasma and cosmic.

2. **home-manager:** Here we have the shared + host-specific home-manager setups.
   - **`common/`** — everything that's shared across all users (shell, editor, terminal, apps, etc.).
   - **`king/`** — the host-specific home-manager config for my user (`zachary`), which imports `common`.
     Note: this will NOT enable the home-manager commands. You don't run `home-manager switch` to update home-manager — it's managed through `nixos-rebuild` instead. I built two near-identical PCs so I didn't need to delegate a separate section per host.

3. **hosts:** This defines the system(s) via a customized function `mkHost` in `hosts/default.nix`. Currently there is only **one** host defined: **`king`** (my PC, user `zachary`, desktop `plasma`). Each host declares its `hostname`, `username`, and `desktop`, plus any overlays and extra modules. You can build with:
   - `sudo nixos-rebuild switch --flake .#king`
   - or install from scratch with `sudo nixos-install --flake .#king`
     The `?` (null defaults) in `mkHost` means that if a field like `desktop` is left as `null`, it defaults to what follows. The `hosts/king/` folder itself is split into sub-folders (ai, boot, docker, flatpak, gaming, hardware, network, nix, packages, programs, services) so the per-host config stays organized. (There's also an additional SSH-authorized `queen` user for remote access, but it's not a separate host/flake target.)

4. **modules:** This is where my custom NixOS modules live. There are currently **four**:
   - **`nix-iso`** — generates a customizable NixOS installation ISO, so you can specify the keyboard layout, timezone/location, etc. before the ISO is built (saves fiddling with keyboard settings or a blue-light filter post-install).
   - **`dwarftherapist`**, **`exiled-exchange`** (Exiled Exchange 2), and **`scalpel`** — these are [AppImage](https://appimage.org/) wrappers (`appimageTools.wrapType2`) for desktop apps that aren't in `nixpkgs`. They let me bundle a specific AppImage version as a proper system package.

5. **overlays:** This section is for overriding packages when something needs a build fix or a hardening patch. I currently use **two** overlays (so contrary to what the old README said, I do use overlays):
   - **`goose.nix`** — adds build inputs (sqlite, zstd, oniguruma, aws-lc) to `goose-cli` and `goose-desktop` so they build cleanly.
   - **`path-of-building.nix`** — adds build inputs (aws-lc, zstd) to `rusty-path-of-building`.
     When things break or fail to build, I usually find an existing fix and add/adjust an overlay for it.

6. **secrets:** Secrets are handled with **age**. `secrets/secrets.nix` declares which public keys are allowed to decrypt each secret (e.g. `syncthing_pass.age` is decryptable by my user key). The encrypted `.age` files live alongside and are decrypted at build time. This follows the agenix-style age approach (agenix is a shell-based secret manager; a Rust rewrite called ragenix also exists if you want that).

7. **system:** This is the main system config shared by **all** hosts (imported by every host in `hosts/default.nix`). It's split into sub-folders so it stays organized: `audio`, `fonts`, `network`, `nix`, `packages`, `printer`, `programs`, `security`, and `services`. The parts that differ between machines live in `hosts/king/` instead.

8. **flake.nix & scripts:** `flake.nix` is intentionally minimal — it just wires up the inputs (nixpkgs [nixos-unstable], home-manager, plasma-manager, zen-browser, nix-index-database, nix-flatpak, and NUR) and delegates the heavy lifting to `hosts/default.nix` via `nixosConfigurations = import ./hosts {...}`. So it **does** work with the hosts — you build/run through `.#king`.
   Each script in the repo root and what it does:
   1. **`rebuild.xsh`** — my rebuild script (run via `xonsh`). It's the main way I apply changes. Workflow: it makes a safety backup of your current `/etc/nixos`, copies your repo's config into `/etc/nixos`, then runs `nixos-rebuild` (`boot`, `switch`, or `test`). If the rebuild fails it restores the backup. On success it syncs `flake.lock` back into the repo and optionally commits/pushes to git. Zsh aliases: `nrt` (test), `nrs` (switch), `nrb` (boot), `upflake` (runs `nix flake update`), and more.
   2. **`plasma-update.xsh`** — dumps your active Plasma 6 config with `plasma-manager --dump`, formats the contents into valid Nix, then overwrites `home-manager/king/plasma-manager/default.nix` with them. Run it via the `upplasma` alias. You need to do this whenever you change a Plasma setting, because the next `nixos-rebuild` would otherwise overwrite your plasma settings with the stale dump. Your settings won't immediately reflect the change, but will on your next reboot or log-out / log-in.

I hope this helps. If you have any suggestions, comments, questions, please feel free to contact me on discord directly or in the NixOS discord channel. My username is zbeppers
