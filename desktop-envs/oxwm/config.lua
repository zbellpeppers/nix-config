local modkey = "Mod4"
local terminal = "alacritty"

local colors = {
    bg = "#000000",
    fg = "#d4d4d4",
    red = "#f14c4c",
    cyan = "#9cdcfe",
    green = "#6a9955",
    light_blue = "#4ec9b0",
    blue = "#569cd6",
    purple = "#c586c0",
    yellow = "#dcdcaa",
    orange = "#ce9178",
    grey = "#808080",
    sep = "#3c3c3c",
}

oxwm.set_terminal(terminal)
oxwm.set_modkey(modkey)
oxwm.set_tags({ "1", "2", "3", "4", "5", "6", "7", "8", "9" })

oxwm.set_layout("tiling")
oxwm.set_tag_layout(2, "monocle")
oxwm.set_tag_layout(9, "monocle")
oxwm.set_attach_method("aside")
oxwm.set_floating_position("center")
oxwm.auto_tile(true)
oxwm.tiled_resize_mode(true)

local symbols = {
    tiling = "[T]",
    dwindle = "[D]",
    grid = "[G]",
    monocle = "[M]",
    floating = "[F]",
}

for layout, symbol in pairs(symbols) do
    oxwm.set_layout_symbol(layout, symbol)
end

oxwm.tag.set_back_and_forth(true)
oxwm.monitor.warp_cursor(true)
oxwm.monitor.warp_cursor_on_send(true)

oxwm.border.set_width(2)
oxwm.border.set_focused_color(colors.purple)
oxwm.border.set_unfocused_color(colors.grey)

oxwm.gaps.set_smart(true)
oxwm.gaps.set_inner(5, 5)
oxwm.gaps.set_outer(5, 5)

local rules = {
    -- autostart placement; `class` matches res_class (case-sensitive
    -- substring) — verified live via xprop WM_CLASS, not display names
    { class = "org.garudalinux.firedragon", tag = 1,        monitor = 0 },
    { class = "steam",                      tag = 2,        monitor = 0 },
    { class = "vesktop",                    tag = 1,        monitor = 1 },
    { class = "kdeconnect.sms",             tag = 1,        monitor = 1 },
    { class = "dev.zed.Zed",                tag = 2,        monitor = 1 },
    { class = "proton-mail",                tag = 3,        monitor = 1 },
    { instance = "gimp",                    floating = true },
    { class = "mpv",                        floating = true },
    { class = "simple-scan",                floating = true },
    { class = "System-config-printer",      floating = true },
    { title = "Picture-in-Picture",         floating = true },
}

for _, rule in ipairs(rules) do
    oxwm.rule.add(rule)
end

local function sep()
    return oxwm.bar.block.static({
        text = "│",
        interval = 999999999,
        color = colors.sep,
        underline = false,
    })
end

local blocks = {
    oxwm.bar.block.datetime({
        format = "󰸘 {}",
        date_format = "%a, %b %d - %I:%M %P",
        interval = 1,
        color = colors.cyan,
        underline = true,
    }),
    sep(),
    -- shell block: no native vram block; command prints "used/total GB"
    -- (absolute path: oxwm's /bin/sh inherits no PATH from the session)
    oxwm.bar.block.shell({
        format = " Vram: {}",
        command = "/etc/profiles/per-user/zachary/bin/vram-usage",
        interval = 5,
        color = colors.orange,
        underline = true,
        click = { command = terminal .. " -e btm", floating = true },
    }),
    sep(),
    oxwm.bar.block.ram({
        format = "󰍛 Ram: {used}/{total} GB",
        interval = 5,
        color = colors.light_blue,
        underline = true,
        click = { command = terminal .. " -e btm", floating = true },
    }),
    sep(),
    oxwm.bar.block.systray({}),
}

oxwm.bar.set_font("Iosevka Nerd Font:size=12")
oxwm.bar.set_position("top")
oxwm.bar.set_hide_vacant_tags(false)
oxwm.bar.set_blocks(blocks)
oxwm.bar.set_scheme_normal(colors.fg, colors.bg, "#444444")
oxwm.bar.set_scheme_occupied(colors.blue, colors.bg, colors.cyan)
oxwm.bar.set_scheme_selected(colors.blue, colors.bg, colors.purple)
oxwm.bar.set_scheme_urgent(colors.red, colors.bg, colors.red)

oxwm.key.bind({ modkey }, "Return", oxwm.spawn_terminal())
oxwm.key.bind({ modkey }, "D", oxwm.spawn("rofi -show drun")) -- drun sorts by launch history (most used first)
oxwm.key.bind({ modkey }, "E", oxwm.spawn("thunar"))
oxwm.key.bind({ modkey }, "Q", oxwm.client.kill())

-- hardware volume keys: volume-osd (wpctl + dunst popup, 3% steps)
-- string form only: oxwm's array spawn keeps just the first element
-- (unless it's {"sh", "-c", cmd}); absolute path, since oxwm's sh
-- inherits no PATH from the SDDM X11 session
local volumeOsd = "/etc/profiles/per-user/zachary/bin/volume-osd"
oxwm.key.bind({}, "XF86AudioRaiseVolume", oxwm.spawn(volumeOsd .. " up"))
oxwm.key.bind({}, "XF86AudioLowerVolume", oxwm.spawn(volumeOsd .. " down"))
oxwm.key.bind({}, "XF86AudioMute", oxwm.spawn(volumeOsd .. " mute"))

-- brightness: DDC/CI hardware backlight, 5% steps, both monitors
local brightness = "/etc/profiles/per-user/zachary/bin/brightness"
oxwm.key.bind({}, "XF86MonBrightnessUp", oxwm.spawn(brightness .. " up"))
oxwm.key.bind({}, "XF86MonBrightnessDown", oxwm.spawn(brightness .. " down"))

-- lock now: lock-screen (DPMS while locked); idle lock via xautolock in autostart.lua
local lockScreen = "/etc/profiles/per-user/zachary/bin/lock-screen"
oxwm.key.bind({ modkey, "Shift" }, "L", oxwm.spawn(lockScreen))
oxwm.key.bind({}, "XF86ScreenLock", oxwm.spawn(lockScreen))

oxwm.key.bind({ modkey, "Shift" }, "S", oxwm.spawn("screenshot"))  -- drag-select screenshot: save + clipboard

oxwm.key.bind({ modkey }, "V", oxwm.spawn("notification-history")) -- dunst history in rofi (newest first; pick re-displays)

-- print & scan: queue is declarative (hosts/king/printer), these open the GUIs
-- (absolute paths, like volume-osd: oxwm's sh inherits no PATH)
oxwm.key.bind({ modkey, "Shift" }, "P", oxwm.spawn("/run/current-system/sw/bin/system-config-printer")) -- Print Settings (CUPS)
oxwm.key.bind({ modkey, "Shift" }, "X", oxwm.spawn("/etc/profiles/per-user/zachary/bin/simple-scan")) -- scanner (SANE/airscan)

oxwm.key.bind({ modkey, "Shift" }, "Slash", oxwm.show_keybinds())
oxwm.key.bind({ modkey, "Shift" }, "F", oxwm.client.toggle_fullscreen())
oxwm.key.bind({ modkey, "Shift" }, "Space", oxwm.client.toggle_floating())
oxwm.key.bind({ modkey, "Shift" }, "Q", oxwm.quit())
oxwm.key.bind({ modkey, "Shift" }, "R", oxwm.restart())

oxwm.key.bind({ modkey }, "A", oxwm.toggle_gaps())
oxwm.key.bind({ modkey }, "B", oxwm.toggle_bar())

oxwm.key.bind({ modkey }, "N", oxwm.layout.cycle())
oxwm.key.bind({ modkey }, "C", oxwm.layout.set("tiling"))
oxwm.key.bind({ modkey }, "M", oxwm.layout.set("monocle"))
oxwm.key.bind({ modkey }, "G", oxwm.layout.set("grid"))

oxwm.key.bind({ modkey }, "H", oxwm.set_master_factor(-50))
oxwm.key.bind({ modkey }, "L", oxwm.set_master_factor(50))
oxwm.key.bind({ modkey }, "I", oxwm.inc_num_master(1))
oxwm.key.bind({ modkey }, "P", oxwm.inc_num_master(-1))

oxwm.key.bind({ modkey }, "J", oxwm.client.focus_stack(1))
oxwm.key.bind({ modkey }, "K", oxwm.client.focus_stack(-1))
oxwm.key.bind({ modkey, "Shift" }, "J", oxwm.client.move_stack(1))
oxwm.key.bind({ modkey, "Shift" }, "K", oxwm.client.move_stack(-1))

oxwm.key.bind({ modkey }, "Comma", oxwm.monitor.focus(-1))
oxwm.key.bind({ modkey }, "Period", oxwm.monitor.focus(1))
oxwm.key.bind({ modkey, "Shift" }, "Comma", oxwm.monitor.tag(-1))
oxwm.key.bind({ modkey, "Shift" }, "Period", oxwm.monitor.tag(1))

oxwm.key.bind({ modkey }, "Tab", oxwm.tag.view_next_nonempty())
oxwm.key.bind({ modkey, "Shift" }, "Tab", oxwm.tag.view_previous_nonempty())

for i = 1, 9 do
    local key = tostring(i)
    local tag = i - 1
    oxwm.key.bind({ modkey }, key, oxwm.tag.view(tag))
    oxwm.key.bind({ modkey, "Shift" }, key, oxwm.tag.move_to(tag))
    oxwm.key.bind({ modkey, "Control" }, key, oxwm.tag.toggleview(tag))
    oxwm.key.bind({ modkey, "Control", "Shift" }, key, oxwm.tag.toggletag(tag))
end

-- autostart list lives in autostart.lua (deployed alongside this file)
local oxwm_dir = (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/oxwm"
for _, cmd in ipairs(dofile(oxwm_dir .. "/autostart.lua")) do
    oxwm.autostart(cmd)
end
