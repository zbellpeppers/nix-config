{pkgs, ...}: let
  # Screenshot: drag a box with maim, save to ~/Pictures/Screenshots/
  # and copy the PNG to the clipboard (xclip).
  screenshot = pkgs.writeShellScriptBin "screenshot" ''
    dir="$HOME/Pictures/Screenshots"
    mkdir -p "$dir"
    file="$dir/$(date +%Y-%m-%d_%H-%M-%S).png"
    /etc/profiles/per-user/zachary/bin/maim -s | tee "$file" | /etc/profiles/per-user/zachary/bin/xclip -selection clipboard -t image/png
  '';
in {
  home.packages = with pkgs; [
    screenshot # Super+Shift+S: save + clipboard
    maim # screenshot capture (drag-select)
    xclip # clipboard for screenshot PNG
  ];
}
