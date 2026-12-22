{
  inputs,
  lib,
  pkgs,
  ...
}: let
  # Upstream oxwm hardcodes XCreateFontCursor (font cursor set, ignores
  # XCURSOR_THEME). Patch it to load Xcursor theme cursors instead,
  # falling back to font cursors when the theme lacks a shape.
  # Package from the upstream flake (tag-pinned in flake.nix), not
  # nixpkgs; the windowManager module itself stays nixpkgs'.
  oxwmXcursor =
    inputs.oxwm.packages.${pkgs.stdenv.hostPlatform.system}.oxwm.overrideAttrs (old: {
      buildInputs = old.buildInputs ++ [pkgs.libxcursor];
      postPatch =
        (old.postPatch or "")
        + ''
          patch -p1 < ${./patches/xcursor-theme.patch}
        '';
    });
in {
  # i3lock (lock-screen helper) authenticates via PAM service "i3lock";
  # without a declared service PAM falls back to `other` (pam_deny) and
  # no password ever unlocks. enable = true is required: the submodule
  # defaults it to false and no file is generated while disabled.
  security.pam.services.i3lock.enable = true;

  # Thunar File Manager
  programs.thunar = {
    enable = true;
    plugins = with pkgs; [
      thunar-archive-plugin
      thunar-volman
    ];
  };

  services = {
    # oxwm is X11-only. greetd + tuigreet (TUI greeter; X11 sessions get
    # a `startx` wrapper by default, so the oxwm .desktop just works).
    # Plasma stays the live desktop — this fragment only takes effect
    # with desktop = "oxwm".
    xserver.enable = true;
    # Export the generated config as /etc/X11/xorg.conf: startx runs X
    # with no -config, so without this X never sees the ModulePaths
    # (libinput) and keyboard/mouse never load.
    xserver.exportConfiguration = true;
    greetd = {
      enable = true;
      useTextGreeter = true;
      settings.default_session.command =
        # Only zachary (uid 1000) is selectable: the user menu is
        # pinned to uid 1000..1000, so queen (1001, SSH-only, no local
        # password) never appears. F3 picks the oxwm session once;
        # --remember-session keeps it afterwards.
        lib.concatStringsSep " " [
          (lib.getExe pkgs.tuigreet)
          "--time"
          "--remember"
          "--remember-session"
          "--user-menu"
          "--user-menu-min-uid 1000"
          "--user-menu-max-uid 1000"
        ];
    };
    xserver.windowManager.oxwm.enable = true;
    xserver.windowManager.oxwm.package = oxwmXcursor;
    # Match Plasma's kcminputrc PointerAcceleration=-0.100 (X11 default
    # 0.0 felt faster). Applies to all pointer devices at X start;
    # Plasma overrides it from its own config, so no-op there.
    xserver.config = lib.mkAfter ''
      Section "InputClass"
        Identifier "libinput pointer accel"
        MatchIsPointer "true"
        Option "AccelSpeed" "-0.1"
      EndSection
    '';
  };

  # Cursor: Simp1e Breeze variant at 32px (default is 24). Env vars
  # are read by libXcursor at client startup; no Xresources merge
  # happens under greetd, so this is the reliable declarative route.
  environment = {
    systemPackages = with pkgs; [
      simp1e-cursors
      xclip
      # tuigreet launches X11 sessions via `startx`; services.xserver
      # alone does not install it (SDDM started X directly).
      xinit
    ];
    # startx uses this instead of its no-config default; passes the
    # exported xorg.conf (ModulePaths, InputClass) to X explicitly.
    etc."X11/xinit/xserverrc" = {
      mode = "0755";
      text = ''
        #!/bin/sh
        exec /run/current-system/sw/bin/X \
          -config /etc/X11/xorg.conf \
          -xkbdir /etc/X11/xkb \
          -nolisten tcp \
          -ardelay 275 -arinterval 32 \
          "$@"
      '';
    };
    sessionVariables = {
      XCURSOR_THEME = "Simp1e-Breeze";
      XCURSOR_SIZE = "24";
      # greetd/oxwm sets no XDG_CURRENT_DESKTOP; apps that assume one
      # (persepolis: unguarded .lower() on the env var) crash at startup.
      XDG_CURRENT_DESKTOP = "oxwm";
    };
  };

  # flatpak (hosts/king/flatpak) asserts on this; plasma6 sets it itself.
  # config.common.default is required since xdg-desktop-portal 1.17:
  # extraPortals installs the backend but does not select it.
  xdg.portal = {
    enable = true;
    extraPortals = [pkgs.xdg-desktop-portal-gtk];
    config.common.default = ["gtk"];
  };
}
