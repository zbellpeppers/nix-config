{
  lib,
  appimageTools,
  fetchurl,
}: let
  pname = "dwarftherapist";
  version = "42.1.21";

  src = fetchurl {
    url = "https://github.com/Dwarf-Therapist/Dwarf-Therapist/releases/download/v${version}/DwarfTherapist-v${version}-linux-x86_64.AppImage";
    hash = "sha256-qoWbCcg6NG3s91aFfFt5zn95HwkTHJRMh6K6/8pJCYU=";
  };

  appimageContents = appimageTools.extractType2 {inherit pname version src;};
in
  appimageTools.wrapType2 {
    inherit pname version src;

    extraInstallCommands = ''
      install -m 444 -D ${appimageContents}/usr/share/applications/dwarftherapist.desktop \
        $out/share/applications/${pname}.desktop

      # Install all available icon sizes
      for size in 16x16 32x32 48x48 64x64 128x128 256x256 512x512; do
        icon="${appimageContents}/usr/share/icons/hicolor/$size/apps/dwarftherapist.png"
        if [ -f "$icon" ]; then
          install -m 444 -D "$icon" \
            "$out/share/icons/hicolor/$size/apps/${pname}.png"
        fi
      done

      substituteInPlace $out/share/applications/${pname}.desktop \
        --replace 'Exec=AppRun' 'Exec=${pname}' \
        --replace 'Exec=dwarftherapist' 'Exec=${pname}' \
        --replace 'Icon=dwarftherapist' 'Icon=${pname}'
    '';

    meta = {
      description = "Tool for managing dwarves in Dwarf Fortress";
      homepage = "https://github.com/Dwarf-Therapist/Dwarf-Therapist";
      license = lib.licenses.mit;
      platforms = ["x86_64-linux"];
      mainProgram = "dwarf-therapist";
    };
  }
