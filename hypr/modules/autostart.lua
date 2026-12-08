-- Эквивалент exec-once. Перезагрузка конфига не запускает вторую копию программ.
hl.on("hyprland.start", function()
    local commands = {
        "systemctl --user import-environment PATH WAYLAND_DISPLAY XDG_CURRENT_DESKTOP",
        "dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP",
        "hyprpaper",
        "mako",
        "waybar",
        "hypridle",
        "hyprsunset",
        "kanshi",
        "swayosd-server",
        "systemctl --user start hyprpolkitagent",
        "nm-applet --indicator",
        "blueman-applet",
        "udiskie --tray",
        "wl-paste --type text --watch cliphist store",
        "wl-paste --type image --watch cliphist store",
        "xdg-user-dirs-update",
        [["${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/check-config.sh"]],
        [[sh "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/start-network-apps.sh"]],
        -- Сохранены возможные действия .zshrc при входе. Переменные живут в этом дочернем zsh.
        [[zsh -c 'source "$HOME/.config/zsh/.zshrc"']],
        [["$HOME/.local/bin/start-hyprlock-audio"]],
    }
    for _, command in ipairs(commands) do
        hl.exec_cmd(command)
    end
    hl.exec_cmd([[kitty --session "${XDG_CONFIG_HOME:-$HOME/.config}/kitty/autostart.session"]], { workspace = "7 silent" })
end)
