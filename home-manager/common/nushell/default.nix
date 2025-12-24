{ ... }:
{
  programs.zoxide = {
    enableNushellIntegration = true;
    enable = true;
  };
  programs.starship = {
    enableNushellIntegration = true;
    enable = true;
  };
  programs.lazygit = {
    enableNushellIntegration = true;
    enable = true;
  };
  programs.carapace = {
    enableNushellIntegration = true;
    enable = true;
  };
  programs.nushell = {
    enable = true;
    configFile.text = ''
      use std/util "path add"

      #### Variables
      let os = (
          open /etc/os-release
          | lines
          | parse "{key}={value}"
          | update value { str trim --char '"' }
          | transpose -r -d
          | get ID
      )

      #### Initialize Zellij
      if $env.user == "sarah" {
          if "ZELLIJ" not-in ($env | columns) {
              if "ZELLIJ_AUTO_ATTACH" in ($env | columns) and $env.ZELLIJ_AUTO_ATTACH == "true" {
                  zellij attach -c
              } else {
                  zellij
              }
              if "ZELLIJ_AUTO_EXIT" in ($env | columns) and $env.ZELLIJ_AUTO_EXIT == "true" {
                  exit
              }
          }
      }

      if $os == "nixos" {
           if "ZELLIJ" not-in ($env | columns) {
              if "ZELLIJ_AUTO_ATTACH" in ($env | columns) and $env.ZELLIJ_AUTO_ATTACH == "true" {
                  zellij attach -c
              } else {
                  zellij
              }
              if "ZELLIJ_AUTO_EXIT" in ($env | columns) and $env.ZELLIJ_AUTO_EXIT == "true" {
                  exit
              }
          }
      }

      #### Enviromental Variables
      if $os == "arch" {
          $env.EDITOR = 'helix'
          $env.VISUAL = 'helix'
      } else {
          $env.EDITOR = 'hx'
          $env.VISUAL = 'hx'
      }

      $env._ZO_ECHO = 1
      $env._ZO_RESOLVE_SYMLINKS = 1
      # Format man pages with bat
      # $env.MANROFFOPT="-c"
      # $env.MANPAGER="sh -c 'col -bx | bat -l man -p'"

      # Set various paths
      $env.NU_LIB_DIRS = [
          ($nu.default-config-dir | path join 'modules')
      ]
      # $nu.data-dir | path join "vendor/autoload/starship.nu"
      path add ($env.HOME | path join ".local" "bin")
      path add ($env.HOME | path join "go" "bin")
      path add ($env.HOME | path join ".cargo" "bin")

      # Setup history
      $env.config.history = {
          max_size: 10_000
          file_format: "sqlite" # or "plaintext", sqlite is recommended for performance
          isolation: true       # Optional: keeps per-session history clean
          sync_on_enter: true   # Optional: saves history immediately
      }

      # Enable command highlighting
      $env.config.highlight_resolved_externals = true

      $env.config.color_config = {
          separator: default
          leading_trailing_space_bg: { attr: n }
          header: green_bold
          empty: blue
          bool: light_cyan
          int: default
          filesize: cyan
          duration: default
          datetime: purple
          range: default
          float: default
          string: default
          nothing: default
          binary: default
          cell-path: default
          row_index: green_bold
          record: default
          list: default
          closure: green_bold
          glob:cyan_bold
          block: default
          hints: dark_gray
          search_result: { bg: red fg: default }
          shape_binary: purple_bold
          shape_block: blue_bold
          shape_bool: light_cyan
          shape_closure: green_bold
          shape_custom: green
          shape_datetime: cyan_bold
          shape_directory: { fg: "green" attr: "u" }
          shape_external: cyan
          shape_externalarg: green_bold
          shape_external_resolved: light_yellow_bold
          shape_filepath: { fg: "green" attr: "u" }
          shape_flag: blue_bold
          shape_float: purple_bold
          shape_glob_interpolation: cyan_bold
          shape_globpattern: { fg: "green" attr: "b" }
          shape_int: purple_bold
          shape_internalcall: cyan_bold
          shape_keyword: cyan_bold
          shape_list: cyan_bold
          shape_literal: blue
          shape_match_pattern: green
          shape_matching_brackets: { attr: u }
          shape_nothing: light_cyan
          shape_operator: yellow
          shape_pipe: purple_bold
          shape_range: yellow_bold
          shape_record: cyan_bold
          shape_redirection: purple_bold
          shape_signature: green_bold
          shape_string: green
          shape_string_interpolation: cyan_bold
          shape_table: blue_bold
          shape_variable: purple
          shape_vardecl: purple
          shape_raw_string: light_purple
          shape_garbage: {
              fg: default
              bg: red
              attr: b
          }
      }

      #### Functions
      def extract [file: path] {
          if not ($file | path exists) {
              error make {msg: $"File '($file)' not found."}
          }
          let f = ($file | str downcase)
              if ($f | str ends-with ".tar.bz2") or ($f | str ends-with ".tbz2") {
              ^tar xjf $file
          } else if ($f | str ends-with ".tar.gz") or ($f | str ends-with ".tgz") {
              ^tar xzf $file
          } else if ($f | str ends-with ".bz2") {
              ^bunzip2 $file
          } else if ($f | str ends-with ".rar") {
              ^unrar x $file
          } else if ($f | str ends-with ".gz") {
              ^gunzip $file
          } else if ($f | str ends-with ".tar") {
              ^tar xf $file
          } else if ($f | str ends-with ".zip") {
              ^unzip $file
          } else if ($f | str ends-with ".z") {
              ^uncompress $file
          } else if ($f | str ends-with ".7z") {
              ^7z x $file
          } else {
              print $"($file) cannot be extracted via ex()"
          }
      }

      def checkport [port: int] {
          let has_ss = (which ss | is-not-empty)
          let has_lsof = (which lsof | is-not-empty)

          if not $has_ss and not $has_lsof {
              error make {msg: "Error: Both of the programs 'ss' and 'lsof' were not found on this machine. Please install them and try again."}
          }
          let result = if $has_ss {
              ^ss -tuln | grep $":($port) " | complete
          } else {
              ^lsof -i $":($port)" | complete
          }
          if ($result.stdout | is-not-empty) {
              print $"Port ($port) is IN USE"
              print ($result.stdout | str trim)
          } else {
              print $"Port ($port) is AVAILABLE"
              }
      }

      #### Aliases
      # Necesse game commands
      alias necesse_up = bash /home/zachary/.steam/debian-installation/steamapps/common/"Necesse Dedicated Server"/StartServer-nogui.sh

      # Pixi commands
      alias prm = pixi run mojo

      # Shell Configuration
      # Adjusted paths for Zsh/Arch standards
      alias config = hx $"($env.HOME)/nix-config/home-manager/common/nushell/default.nix"

      # Git
      alias lg = lazygit

      # Server commands
      alias mountnfs = sudo mount -av
      def remountnfs [] {
          sudo umount /mnt/nfs
          sudo mount -av
      }
      alias unmountnfs = sudo umount /mnt/nfs

      # Docker Commands
      alias ldock = lazydocker
      def dockcdown [] {
        docker compose stop
        docker compose down
      }
      alias dockcup = docker compose up -d
      alias dockcrestart = docker compose restart
      def dockupdate [] {
        docker compose stop
        docker compose pull
        docker compose up -d
      }

      # Minecraft aliases
      alias fa = ferium add
      alias fr = ferium remove
      alias fup = ferium upgrade

      # Package Management
      def refresh [] {
          if $os == "arch" {
              sudo pacman -Sy
          } else if $os == "debian" {
              sudo apt update
          } else {
              error make {msg: "The detected operating system is neither opensuse or debian."}
          }
      }
      def updat [] {
          if $os == "arch" {
              sudo pacman -Syu
          } else if $os == "debian" {
              sudo apt update
          } else {
              error make {msg: "The detected operating system is neither opensuse or debian."}
          }
      }
      def full-upgrade [] {
          if $os == "arch" {
              sudo pacman -Syu
          } else if $os == "debian" {
              sudo apt full-upgrade
          } else {
              error make {msg: "The detected operating system is neither opensuse or debian."}
          }
      }
      def install [...pkg: string] {
          if $os == "arch" {
              sudo pacman -S ...$pkg
          } else if $os == "debian" {
              sudo apt install ...$pkg
          } else {
              error make {msg: "The detected operating system is neither opensuse or debian."}
          }
      }
      def search [pkg: string] {
          if $os == "arch" {
              sudo pacman -Ss $pkg
          } else if $os == "debian" {
              apt search $pkg
          } else {
              error make {msg: "The detected operating system is neither opensuse or debian."}
          }
      }
      def remove [...pkg: string] {
          if $os == "arch" {
              sudo pacman -Rns ...$pkg
          } else if $os == "debian" {
              sudo apt remove ...$pkg
          } else {
              error make {msg: "The detected operating system is neither opensuse or debian."}
          }
      }
      def purge [...pkg: string] {
          if $os == "arch" {
              sudo pacman -Rns ...$pkg
          } else if $os == "debian" {
              sudo apt purge ...$pkg
          } else {
              error make {msg: "The detected operating system is neither opensuse or debian."}
          }
      }
      def list [] {
          if $os == "arch" {
              pacman -Q
          } else if $os == "debian" {
              apt list --installed
          } else {
              error make {msg: "The detected operating system is neither opensuse or debian."}
          }
      }
      def info [pkg: string] {
          if $os == "arch" {
              sudo pacman -Si $pkg
          } else if $os == "debian" {
              apt show $pkg
          } else {
              error make {msg: "The detected operating system is neither opensuse or debian."}
          }
      }
      def clean [] {
          if $os == "arch" {
              let orphans = (pacman -Qtdq)
              if ($orphans | is-empty) {
                  echo "No orphaned packages to remove."
              } else {
                  sudo pacman -Rns $orphans
              }
          } else if $os == "debian" {
              echo "This function does not have a debian equivalent"
          } else {
              error make {msg: "The detected operating system is neither opensuse or debian."}
          }
      }

      # Common Use
      def grubup [] {
          if $os == "arch" {
              sudo grub2-mkconfig -o /boot/grub2/grub.cfg
          } else if $os == "debian" {
              sudo update-grub
          } else {
              error make {msg: "The detected operating system is neither opensuse or debian."}
          }
      }
      alias ratemirrors = sudo netselect-apt -t 5 -c US stable
      alias tarnow = tar -acf
      alias untar = tar -zxvf
      alias grubup = sudo grub2-mkconfig -o /boot/grub2/grub.cfg
      alias wget = wget -c
      alias grep = grep --color = auto
      alias fgrep = fgrep --color = auto
      alias egrep = egrep --color = auto
      alias hw = lshw -short
      alias ls = ^eza -al --color=always --group-directories-first --icons

      # Systemd Service Management
      alias scstat = sudo systemctl status
      alias scstart = sudo systemctl start
      alias scstop = sudo systemctl stop
      alias screstart = sudo systemctl restart
      alias scenable = sudo systemctl enable
      alias scdisable = sudo systemctl disable
      alias screload = sudo systemctl reload
      alias scdreload = sudo systemctl daemon-reload

      # User Systemd Service Management
      alias uscstat = systemctl --user status
      alias uscstart = systemctl --user start
      alias uscstop = systemctl --user stop
      alias uscrestart = systemctl --user restart
      alias uscenable = systemctl --user enable
      alias uscdisable = systemctl --user disable
      alias uscreload = systemctl --user reload
      alias uscdreload = systemctl --user daemon-reload

      # Network Utilities
      alias ports = ss -tulanp

      # Power Management
      alias reboot  =  systemctl reboot
      alias shutdown = systemctl shutdown
      alias poweroff = systemctl poweroff
      alias halt = systemctl halt

      # Nixos specific
      def upflake [] {
        cd ($env.HOME)/nix-config
        nix flake update
      }
      alias nrs = ^($env.HOME)/nix-config/rebuild.nu switch
      alias nrbd = ^($env.HOME)/nix-config/rebuild.nu build
      alias nrba = ^($env.HOME)/nix-config/rebuild.nu build-activate
      alias nrb = ^($env.HOME)/nix-config/rebuild.nu boot
      alias nrt = ^($env.HOME)/nix-config/rebuild.nu test
      alias garbage = sudo nix-collect-garbage -d
      alias nixsearch = nix search nixpkgs
      alias upplasma = ^($env.HOME)/nix-config/update-plasma.nu
    '';
  };
}
