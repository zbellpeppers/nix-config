{pkgs, ...}: let
  # Notification history in rofi (Super+V): newest first, from
  # `dunstctl history` (raw array order — do NOT sort by id, the
  # volume/brightness popups reuse replace-ids 9999/9998). Selecting
  # an entry re-displays it via `dunstctl history-pop`.
  notificationHistory = pkgs.writeShellScriptBin "notification-history" ''
    export PATH=/run/current-system/sw/bin:/etc/profiles/per-user/zachary/bin:/usr/bin:/bin
    DUNSTCTL=/etc/profiles/per-user/zachary/bin/dunstctl
    JQ=/run/current-system/sw/bin/jq
    ROFI=/etc/profiles/per-user/zachary/bin/rofi
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    # Also hide FireDragon "Session complete" entries already in history
    # (the dunstrc rule keeps new ones out entirely).
    "$DUNSTCTL" history | "$JQ" -r '.data[0][] | select(.summary.data != "Session complete" or .appname.data != "FireDragon") | [.id.data, .summary.data, .appname.data, ((.body.data // "") | split("\n")[0])] | @tsv' > "$tmp/history.tsv" || exit 0
    [ -s "$tmp/history.tsv" ] || exit 0
    cut -f2- "$tmp/history.tsv" | sed 's/\t/ — /g' > "$tmp/history.txt"
    idx=$("$ROFI" -dmenu -p 'Notification history' -format 'i' -i < "$tmp/history.txt") || exit 0
    [ -n "$idx" ] || exit 0
    id=$(sed -n "$((idx + 1))p" "$tmp/history.tsv" | cut -f1)
    [ -n "$id" ] && "$DUNSTCTL" history-pop "$id"
  '';
in {
  home.packages = [notificationHistory]; # Super+V: notification history in rofi
}
