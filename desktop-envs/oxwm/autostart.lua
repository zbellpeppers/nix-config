-- oxwm autostart: one command string per entry, run in order at login
-- (loaded by config.lua via dofile; string form only). Placement of
-- windows is via the rules in config.lua. Edit this file, rebuild,
-- re-login — Super+Shift+R reloads config but does not re-run autostart.
return {
    -- 165 Hz on both panels (xrandr defaults to 60 Hz preferred mode;
    -- first, so picom starts at the final refresh rate)
    "xrandr --output DisplayPort-0 --mode 1920x1080 --rate 165 --pos 0x0 --output DisplayPort-1 --mode 1920x1080 --rate 165 --pos 1920x0",
    "picom",
    "zen",            -- placed on monitor 0 / tag 1 by the rules in config.lua
    "steam",          -- monitor 0 / tag 2
    "vesktop",        -- monitor 1 / tag 1
    "kdeconnect-sms", -- monitor 1 / tag 1
    "zeditor",        -- monitor 1 / tag 2
    "proton-mail",    -- monitor 1 / tag 3
    "dunst",
    "nm-applet",
    "blueman-applet",      -- bluetooth tray icon: pair/connect speaker
    "redshift -P -O 2000", -- constant 2000K (XRandR gamma, like Plasma NightColor Constant)
    -- idle lock: warn 30s before locking at 10 min idle; lock-screen
    -- turns monitors off 60s into the lock (DPMS while locked only).
    -- maybe-lock/maybe-notify-lock defer while MPRIS media is Playing
    -- (xautolock only sees X input events); a deferred lock restarts
    -- the 10-min countdown. Manual Super+Shift+L stays ungated.
    -- xautolock feeds -locker/-notifier to /bin/sh, so quote them.
    "xautolock -time 10 -locker '/etc/profiles/per-user/zachary/bin/maybe-lock' -notify 30 -notifier '/etc/profiles/per-user/zachary/bin/maybe-notify-lock'"
}
