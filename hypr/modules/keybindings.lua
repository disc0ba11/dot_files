local apps = require("modules.environment")
local super = apps.mainMod .. " + "
local dsp = hl.dsp

-- Приложения и окна
hl.bind(super .. "T", dsp.exec_cmd(apps.terminal))
hl.bind(super .. "B", dsp.exec_cmd(apps.browser))
hl.bind(super .. "R", dsp.exec_cmd(apps.launcher))
hl.bind(super .. "Q", dsp.window.close())
hl.bind(super .. "V", dsp.window.float({ action = "toggle" }))
hl.bind(super .. "F", dsp.window.fullscreen({ action = "toggle", mode = "fullscreen" }))
hl.bind(super .. "SHIFT + P", dsp.window.pseudo())
hl.bind(super .. "J", dsp.layout("togglesplit"))

local lock = dsp.exec_cmd([["${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/lock-osaka.sh"]])
hl.bind(super .. "L", lock)
hl.bind(super .. "Escape", lock)
hl.bind(super .. "SHIFT + R", dsp.exec_cmd("hyprctl reload"))
hl.bind(super .. "SHIFT + E", dsp.exec_cmd([["${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/session-menu.sh"]]))
hl.bind(super .. "C", dsp.exec_cmd([["${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/clipboard-menu.sh"]]))
hl.bind(super .. "ALT + R", dsp.exec_cmd([["${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/record-screen.sh"]]))
hl.bind(super .. "ALT + S", dsp.exec_cmd([["${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/record-screen.sh" region]]))

-- XKB переключает us/ru. Эти бинды в обоих порядках нажатия только обновляют Waybar.
local updateLayout = dsp.exec_cmd([[pkill --signal RTMIN+1 -f '[g]et_keyboard_layout[.]sh']])
hl.bind("SHIFT + Alt_L", updateLayout, { non_consuming = true })
hl.bind("ALT + Shift_L", updateLayout, { non_consuming = true })

-- Print делает снимок именно сфокусированного монитора и открывает его в Satty.
hl.bind("Print", dsp.exec_cmd([=[output=$(hyprctl -j monitors | jq -er '.[] | select(.focused) | .name') && grim -o "$output" - | satty --filename - --initial-tool crop]=]))

-- Звук и яркость доступны и при блокировке. Mute срабатывает один раз на нажатие.
local repeatLocked = { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume", dsp.exec_cmd("swayosd-client --output-volume raise"), repeatLocked)
hl.bind("XF86AudioLowerVolume", dsp.exec_cmd("swayosd-client --output-volume lower"), repeatLocked)
hl.bind("XF86AudioMute", dsp.exec_cmd("swayosd-client --output-volume mute-toggle"), { locked = true })
hl.bind("XF86AudioMicMute", dsp.exec_cmd("swayosd-client --input-volume mute-toggle"), { locked = true })
hl.bind("XF86MonBrightnessUp", dsp.exec_cmd("swayosd-client --brightness raise"), repeatLocked)
hl.bind("XF86MonBrightnessDown", dsp.exec_cmd("swayosd-client --brightness lower"), repeatLocked)

local music = '"$HOME/.config/zsh/yandex-music-control" '
hl.bind(super .. "comma", dsp.exec_cmd(music .. "previous"))
hl.bind(super .. "period", dsp.exec_cmd(music .. "next"))
hl.bind(super .. "slash", dsp.exec_cmd(music .. "play-pause"))
hl.bind(super .. "M", dsp.exec_cmd([[zsh -ic '~/.config/zsh/ym_like']]))
hl.bind(super .. "N", dsp.exec_cmd(music .. "next-player"))
hl.bind(super .. "SHIFT + slash", dsp.exec_cmd([["$HOME/.config/waybar/scripts/vpn_switch.sh"]]))

-- Стрелки переводят фокус, Shift со стрелкой передвигает окно.
for _, direction in ipairs({ "left", "right", "up", "down" }) do
    hl.bind(super .. direction, dsp.focus({ direction = direction }))
    hl.bind(super .. "SHIFT + " .. direction, dsp.window.move({ direction = direction }))
end

-- 0 соответствует рабочему столу 10. При переносе окна фокус следует за ним.
for workspace = 1, 10 do
    local key = tostring(workspace % 10)
    hl.bind(super .. key, dsp.focus({ workspace = workspace }))
    hl.bind(super .. "SHIFT + " .. key, dsp.window.move({ workspace = workspace, follow = true }))
end

hl.bind(super .. "grave", dsp.exec_cmd([["${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/toggle-monitors.sh"]]))

local function toggleOnLaptop(name)
    local laptop = hl.get_monitor("eDP-1")
    if laptop then
        hl.dispatch(dsp.focus({ monitor = "eDP-1" }))
        hl.dispatch(dsp.workspace.toggle_special(name))
    end
end

hl.bind(super .. "S", function() toggleOnLaptop("magic") end)
hl.bind(super .. "D", function() toggleOnLaptop("code") end)
hl.bind(super .. "A", function() toggleOnLaptop("chatgpt") end)

hl.bind(super .. "mouse:272", dsp.window.drag(),   { mouse = true })
hl.bind(super .. "mouse:273", dsp.window.resize(), { mouse = true })
