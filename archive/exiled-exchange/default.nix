# exiled-exchange — Path of Exile 2 trading app (AppImage).
# Update: bump version, run modules/update.py exiled-exchange (no build). Watch: desktop/icon
# paths in extraInstallCommands, AppImage layout.
{
  lib,
  appimageTools,
  fetchurl,
}: let
  pname = "exiled-exchange-2";
  version = "0.16.3";

  src = fetchurl {
    url = "https://github.com/Kvan7/Exiled-Exchange-2/releases/download/v${version}/Exiled-Exchange-2-${version}.AppImage";
    hash = "sha256-aAHFELdlL7cccpzAW9ROHF1hZDAnQGTLLtDonS0CT2Q=";
  };

  appimageContents = appimageTools.extract {inherit pname version src;};
in
  appimageTools.wrapType2 {
    inherit pname version src;

    # keyboard detection + Electron runtime deps
    extraPkgs = pkgs: [
      pkgs.libxkbfile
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
      pkgs.cups
      pkgs.dbus
      pkgs.expat
      pkgs.libdrm
      pkgs.libxkbcommon
      pkgs.mesa # libgbm
      pkgs.libX11
      pkgs.libXcomposite
      pkgs.libXdamage
      pkgs.libXext
      pkgs.libXfixes
      pkgs.libXrandr
      pkgs.libxcb
      pkgs.systemd # libudev
    ];

    extraInstallCommands = ''
      install -m 444 -D ${appimageContents}/${pname}.desktop $out/share/applications/${pname}.desktop
      install -m 444 -D ${appimageContents}/${pname}.png $out/share/icons/hicolor/512x512/apps/${pname}.png

      # Exec=AppRun → wrapped binary + ozone flag
      substituteInPlace $out/share/applications/${pname}.desktop \
        --replace-fail 'Exec=AppRun' 'Exec=${pname} --ozone-platform=x11'
    '';

    meta = {
      description = "Path of Exile 2 trading app for price checking";
      homepage = "https://github.com/Kvan7/Exiled-Exchange-2";
      license = lib.licenses.gpl3;
      platforms = ["x86_64-linux"];
      mainProgram = "exiled-exchange-2";
    };
  }
