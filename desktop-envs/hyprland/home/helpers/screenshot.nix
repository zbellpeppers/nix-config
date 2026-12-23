{pkgs, ...}: let
  # Screenshot: drag a box with slurp, save to ~/Pictures/Screenshots/
  # and copy the PNG to the clipboard (wl-copy). Wayland replacement
  # for the oxwm maim + xclip helper.
  screenshot = pkgs.writeShellScriptBin "screenshot" ''
    dir="$HOME/Pictures/Screenshots"
    mkdir -p "$dir"
    file="$dir/$(date +%Y-%m-%d_%H-%M-%S).png"
    /etc/profiles/per-user/zachary/bin/grim -g "$(${pkgs.slurp}/bin/slurp)" "$file" && wl-copy --type image/png < "$file"
  '';
in {
  home.packages = with pkgs; [
    screenshot # Super+Shift+S: save + clipboard
    grim # screenshot capture (drag-select)
    slurp # region selection
    wl-clipboard # clipboard for screenshot PNG
  ];
}
