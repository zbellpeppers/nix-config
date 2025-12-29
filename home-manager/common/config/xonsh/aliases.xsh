import shutil
# General
aliases.update({
	"wget":"wget -c",
	"grep":"grep --color = auto",
	"fgrep":"fgrep --color = auto",
	"egrep":"egrep --color = auto",
	"hw":"lshw -short",
	"ports":"ss -tulanp",
	"reboot":"systemctl reboot",
	"shutdown":"systemctl shutdown",
	"poweroff":"systemctl poweroff",
	"halt":"systemctl halt",
	# Systemd
	"scstat":"sudo systemctl status",
	"scstart":"sudo systemctl start",
	"scstop":"sudo systemctl stop",
	"screstart":"sudo systemctl restart",
	"scenable":"sudo systemctl enable",
	"scdisable":"sudo systemctl disable",
	"screload":"sudo systemctl reload",
	"scdreload":"sudo systemctl daemon-reload",
	# Systemd User
	"uscstat":"systemctl --user status",
	"uscstart":"systemctl --user start",
	"uscstop":"systemctl --user stop",
	"uscrestart":"systemctl --user restart",
	"uscenable":"systemctl --user enable",
	"uscdisable":"systemctl --user disable",
	"uscreload":"systemctl --user reload",
	"uscdreload":"systemctl --user daemon-reload"
})

# Xonsh
if $OS == "nixos":
    aliases.update({
        # General
        "config":"hx /home/zachary/nix-config/home-manager/common/config/xonsh/rc.xsh",
        "confal":"hx /home/zachary/nix-config/home-manager/common/config/xonsh/aliases.xsh",
        "reload":"source ~/.config/xonsh/rc.xsh"
    })
else:
    aliases.update({
        # General
        "config":"hx ~/.config/xonsh/rc.xsh",
        "confal":"hx ~/.config/xonsh/aliases.xsh",
        "reload":"source ~/.config/xonsh/rc.xsh"
    })

# Gaming
aliases.update({
	"necesse_up":"/home/zachary/.steam/debian-installation/steamapps/common/'Necesse Dedicated Server'/StartServer-nogui.sh",
	"fa":"ferium add",
	"fr":"ferium remove",
	"fup":"ferium upgrade"
})

# Mounting
aliases.update({
	"mountall":"sudo mount -av",
	"remountnfs":"sudo umount /mnt/nfs && sudo mount -av"
})

# Git
aliases.update({
	"lg":"lazygit"
})

# Docker
aliases.update({
	"ldock":"lazydocker",
	"dockcdown":"docker compose stop && docker compose down",
	"dockcup":"docker compose up -d",
	"dockcrestart":"docker compose restart",
	"dockupdate":"docker compose stop && docker compose pull && docker compose up -d"
})

## Package Dependent
# Ls
if bool(shutil.which("eza")):
	aliases.update({
		"ls":"eza -al --color=always --group-directories-first --icons=always",
		"la":"eza -a --color=always --group-directories-first --icons=always",
		"ll":"eza -l --color=always --group-directories-first --icons=always",
		"lt":"eza -aT --color=always --group-directories-first --icons=always"
	})

## OS Specific
# Nixos
if $OS == "nixos":
	aliases.update({
		"nrt":"{HOME}/nix-config/rebuild.xsh test".format(HOME=$HOME),
		"nrs":"{HOME}/nix-config/rebuild.xsh switch".format(HOME=$HOME),
		"nrb":"{HOME}/nix-config/rebuild.xsh boot".format(HOME=$HOME),
		"nrbd":"{HOME}/nix-config/rebuild.xsh dry-build".format(HOME=$HOME),
		"nrba":"{HOME}/nix-config/rebuild.xsh dry-activate".format(HOME=$HOME),
		"nrbr":"{HOME}/nix-config/rebuild.xsh dry-run".format(HOME=$HOME),
		"upflake":"cd {HOME}/nix-config && nix flake update".format(HOME=$HOME),
		"upplasma":"{HOME}/nix-config/plasma-update.xsh".format(HOME=$HOME)
	})

# Debian
if $OS == "debian":
	aliases.update({
		# Package Management
		"refresh":"sudo apt update",
		"update":"sudo apt update",
		"full-upgrade":"sudo apt full-upgrade",
		"install":"sudo apt install",
		"search":"apt search",
		"remove":"sudo apt remove",
		"purge":"sudo apt purge",
		"list":"apt list --installed",
		"info":"apt show",
		"clean":"sudo apt auto-remove",
		# General
		"grubup":"sudo update-grub",
		"ratemirrors":"sudo netselect-apt -t 5 -c US stable"
	})
