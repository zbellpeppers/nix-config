{
  lib,
  appimageTools,
  fetchurl,
  xorg,
  glib,
  gtk3,
  nss,
  nspr,
  alsa-lib,
  at-spi2-atk,
  at-spi2-core,
  atk,
  cairo,
  pango,
  gdk-pixbuf,
  cups,
  dbus,
  expat,
  libdrm,
  libnotify,
  libuuid,
  libxkbcommon,
  mesa,
  systemd,
}: let
  pname = "scalpel";
  version = "0.9.17";

  src = fetchurl {
    url = "https://github.com/scalpelpoe/scalpel/releases/download/v${version}/Scalpel.AppImage";
    hash = "sha256-hYZ6MkhwkZ0JR29iPyHvMlG6lwABEv0Q0TcfDT77n7g=";
  };

  appimageContents = appimageTools.extractType2 {inherit pname version src;};
in
  appimageTools.wrapType2 {
    inherit pname version src;

    # Standard Electron/Chromium runtime dependencies
    extraPkgs = pkgs: [
      pkgs.glib
      pkgs.gtk3
      pkgs.nss
      pkgs.nspr
      pkgs.alsa-lib
      pkgs.at-spi2-atk
      pkgs.at-spi2-core
      pkgs.atk
      pkgs.cairo
      pkgs.pango
      pkgs.gdk-pixbuf
      pkgs.cups
      pkgs.dbus
      pkgs.expat
      pkgs.libdrm
      pkgs.libnotify
      pkgs.libuuid
      pkgs.libxkbcommon
      pkgs.mesa
      pkgs.systemd # libudev
      pkgs.xorg.libxkbfile # keyboard detection, like exiled-exchange-2
      pkgs.xorg.libX11
      pkgs.xorg.libXcomposite
      pkgs.xorg.libXdamage
      pkgs.xorg.libXext
      pkgs.xorg.libXfixes
      pkgs.xorg.libXrandr
      pkgs.xorg.libxcb
      pkgs.xorg.libxshmfence
    ];

    extraInstallCommands = ''
      # Install the desktop file and icon
      install -m 444 -D ${appimageContents}/${pname}.desktop $out/share/applications/${pname}.desktop
      install -m 444 -D ${appimageContents}/usr/share/icons/hicolor/256x256/apps/${pname}.png \
        $out/share/icons/hicolor/256x256/apps/${pname}.png

      # Fix the Desktop File Exec command (AppImage's own Exec uses AppRun --no-sandbox %U)
      substituteInPlace $out/share/applications/${pname}.desktop \
        --replace 'Exec=AppRun --no-sandbox %U' 'Exec=${pname} --no-sandbox %U'
    '';

    meta = {
      description = "Path of Exile's First Fourth-Party Tool";
      homepage = "https://github.com/scalpelpoe/scalpel";
      license = lib.licenses.agpl3Only;
      platforms = ["x86_64-linux"];
      mainProgram = "scalpel";
    };
  }
