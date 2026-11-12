{ pkgs, ... }:
# Workaround for https://bugs.kde.org/show_bug.cgi?id=527542
# (Plasma 6.8 regression): panels created/cloned on a secondary monitor are
# saved with an unpinned screen (lastScreen=4294967295, i.e. -1) and therefore
# land on the primary screen at every login.
#
# This oneshot user service runs before graphical-session.target is reached,
# i.e. before plasmashell loads its config, and re-pins any panel whose
# screen assignment was lost to screen 1 (the secondary monitor, per
# ~/.config/kwinoutputconfig.json: screen 0 = primary at (0,0), screen 1 =
# secondary at (1920,0)).
#
# Only entries with lastScreen=4294967295 are touched, so panels that are
# correctly pinned (e.g. lastScreen=0) are left alone.
let
  fixScript =
    pkgs.writeShellScriptBin "plasma-panel-fix" ''
      set -euo pipefail

      f="$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc"
      [ -f "$f" ] || exit 0

      "${pkgs.python3}/bin/python3" - "$f" <<'PYEOF'
import re
import sys

path = sys.argv[1]
with open(path) as f:
    lines = f.readlines()

top_re = re.compile(r"^\[Containments\]\[(\d+)\]\s*$")
section_re = re.compile(r"^\[")

sections = []
cur = None

def flush():
    global cur
    if cur is not None:
        sections.append(cur)
    cur = None

for i, line in enumerate(lines):
    if section_re.match(line):
        flush()
        m = top_re.match(line)
        if m:
            cur = {
                "id": m.group(1),
                "header_idx": i,
                "plugin": None,
                "last_idx": None,
                "last_val": None,
            }
    if cur is not None:
        if line.startswith("plugin="):
            cur["plugin"] = line.split("=", 1)[1].strip()
        elif line.startswith("lastScreen="):
            cur["last_idx"] = i
            cur["last_val"] = line.split("=", 1)[1].strip()
flush()

changed = False
for s in sections:
    if s["plugin"] == "org.kde.panel" and s["last_val"] == "4294967295":
        if s["last_idx"] is not None:
            lines[s["last_idx"]] = "lastScreen=1\n"
        else:
            lines.insert(s["header_idx"] + 1, "lastScreen=1\n")
        changed = True

if changed:
    with open(path, "w") as f:
        f.writelines(lines)
    print("plasma-panel-fix: pinned unpinned panel(s) to screen 1")
PYEOF
    '';
in
{
  systemd.user.services.plasma-panel-fix = {
    Unit = {
      Description = "Pin KDE Plasma panels to the secondary screen before session start (KDE bug 527542 workaround)";
      Before = [ "graphical-session.target" ];
    };
    Service = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = [ "${fixScript}/bin/plasma-panel-fix" ];
    };
    Install = {
      WantedBy = [ "graphical-session.target" ];
    };
  };
}
