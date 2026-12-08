-- Распределение приложений по рабочим столам. У Pachca важен initial_class.
hl.window_rule({ match = { class = "^(firefox)$" }, workspace = "1" })
hl.window_rule({ match = { initial_class = "^(pachca)$" }, workspace = "2" })
hl.window_rule({ match = { class = "^(org.telegram.desktop)$" }, workspace = "3" })
hl.window_rule({ match = { class = "^(discord)$" }, workspace = "4" })
hl.window_rule({ match = { class = "^(kitty)$" }, workspace = "7" })
hl.window_rule({ match = { class = "(?i)^codium$" }, monitor = "eDP-1", workspace = "special:code silent" })
hl.window_rule({ match = { class = "^(YandexMusic)$" }, monitor = "eDP-1", workspace = "special:magic silent" })
hl.window_rule({ match = { class = "(?i)^chatgpt$" }, monitor = "eDP-1", workspace = "special:chatgpt silent" })

for _, name in ipairs({ "code", "chatgpt", "magic" }) do
    hl.workspace_rule({ workspace = "special:" .. name, monitor = "eDP-1" })
end

for i = 1, 10 do
    local output = i <= 6 and "eDP-1" or "HDMI-A-1"
    hl.workspace_rule({ workspace = tostring(i), monitor = output })
end

hl.window_rule({
    match = { class = "^(org.pulseaudio.pavucontrol|pavucontrol|nm-connection-editor|blueman-manager)$" },
    float = true,
})
hl.window_rule({ match = { title = "^(Open File|Save File|Choose Files)$" }, float = true })
hl.window_rule({ match = { class = "^(xdg-desktop-portal-gtk)$" }, float = true, no_initial_focus = true })
hl.window_rule({ match = { class = "^(com.gabm.satty)$" }, float = true })
hl.window_rule({
    match = { title = "^(Picture-in-Picture)$" },
    float = true,
    pin = true,
    keep_aspect_ratio = true,
})

-- Только полноэкранное воспроизведение в этих приложениях подавляет idle-таймер.
hl.window_rule({
    match = { class = "^(firefox|librewolf|zen|chromium|google-chrome|brave-browser|vivaldi-stable|mpv|vlc|Celluloid|io.github.celluloid|Pachca|org.telegram.desktop|discord|YandexMusic)$" },
    idle_inhibit = "fullscreen",
})

hl.layer_rule({ match = { namespace = "rofi" }, blur = true, ignore_alpha = 0 })
hl.layer_rule({ match = { namespace = "^(mako|notifications)$" }, blur = true })
hl.layer_rule({ match = { namespace = "waybar" }, blur = true, ignore_alpha = 0 })
