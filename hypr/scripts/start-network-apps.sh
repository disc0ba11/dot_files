#!/bin/sh
scripts="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts"
sh "$scripts/wait-v2rayn.sh" || exit 1
exec hyprctl eval '
    hl.exec_cmd("firefox", { workspace = "1 silent" })
    hl.exec_cmd([["$(xdg-user-dir DOWNLOAD)/Pachca-linux-x86_64.AppImage"]], { workspace = "2 silent" })
    hl.exec_cmd("Telegram", { workspace = "3 silent" })
    hl.exec_cmd([["$HOME/.local/bin/discord-proxy"]], { workspace = "4 silent" })
    hl.exec_cmd("codium", { workspace = "special:code silent" })
    hl.exec_cmd("yandex-music", { workspace = "special:magic silent" })
    hl.exec_cmd([["${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/launch-v2rayn.sh" chatgpt]], { workspace = "special:chatgpt silent" })
'
