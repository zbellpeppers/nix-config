{...}: {
  xonsh = final: prev: {
    xonsh = let
      myPython = prev.python3.override {
        packageOverrides = pyFinal: pyPrev: {
          xonsh = pyFinal.callPackage ../modules/xonsh/unwrapped.nix {};
        };
      };
    in
      prev.callPackage ../modules/xonsh/package.nix {
        python3 = myPython;
      };
  };

  dwarf-therapist = final: prev: {
    dwarf-therapist = prev.dwarf-therapist.overrideAttrs (oldAttrs: {
      postInstall =
        (oldAttrs.postInstall or "")
        + ''
          # Linux memory layouts go here; use osx/ or windows/ on other platforms
          install -Dm644 ${../overlays/therapist.ini} \
            $out/share/dwarftherapist/memory_layouts/linux/my-layout.ini
        '';
    });
  };
}
