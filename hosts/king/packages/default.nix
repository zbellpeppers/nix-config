{
  pkgs,
  zen-browser,
  ...
}: {
  environment.systemPackages = with pkgs; [
    zen-browser.packages."x86_64-linux".default
    rocmPackages.clr
    # Craft bot dependencies
    python313Packages.pillow
    python313Packages.numpy
    python313Packages.easyocr
    python313Packages.pynput
    python313Packages.torchWithRocm
    python313Packages.six
    python313Packages.evdev
    python313Packages.xlib
  ];
}
