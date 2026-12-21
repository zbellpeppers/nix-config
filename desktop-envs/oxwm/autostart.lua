-- oxwm autostart: one command string per entry, run in order at login
-- (loaded by config.lua via dofile; string form only). Placement of
-- windows is via the rules in config.lua. Edit this file, rebuild,
-- re-login — Super+Shift+R reloads config but does not re-run autostart.
return {
    -- 165 Hz on both panels (xrandr defaults to 60 Hz preferred mode;
    -- first, so picom starts at the final refresh rate)
    "xrandr --output DisplayPort-0 --mode 1920x1080 --rate 165 --pos 0x0 --output DisplayPort-1 --mode 1920x1080 --rate 165 --pos 1920x0",
    "picom",
    "firedragon",           -- placed on monitor 0 / tag 1 by the rules in config.lua
    "steam",                -- monitor 0 / tag 2
    "vesktop",              -- monitor 1 / tag 1
    "kdeconnect-sms",       -- monitor 1 / tag 1
    "zeditor",              -- monitor 1 / tag 2
    "dunst",
    "nixpkgs-update-check", -- after dunst: nixpkgs update → notification + bell
    "nm-applet",
    "blueman-applet",       -- bluetooth tray icon: pair/connect speaker
    "redshift -P -O 2000",  -- constant 2000K (XRandR gamma, like Plasma NightColor Constant)
    -- idle lock: warn 30s before locking at 10 min idle; lock-screen
    -- turns monitors off 60s into the lock (DPMS while locked only).
    -- xautolock feeds -locker/-notifier to /bin/sh, so quote them.
    "xautolock -time 10 -locker '/etc/profiles/per-user/zachary/bin/lock-screen' -notify 30 -notifier 'dunstify \"Locking in 30s\"'"
}
