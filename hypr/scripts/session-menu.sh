#!/usr/bin/env bash
# Super+Shift+E. Повторное нажатие закрывает уже открытый Rofi.
if pgrep -u "$UID" -x rofi >/dev/null; then
    pkill -u "$UID" -x rofi
    exit
fi

options=(-dmenu -i -p "" -mesg Session -no-custom)
theme="${XDG_CONFIG_HOME:-$HOME/.config}/rofi/powermenu.rasi"
[[ ! -f "$theme" ]] || options+=(-theme "$theme")
action=$(printf '%s\n' Lock Logout Suspend Reboot Shutdown | rofi "${options[@]}") || exit 0

case "$action" in
    Lock) exec hyprlock ;;
    Logout)
        if command -v uwsm >/dev/null && uwsm check is-active >/dev/null 2>&1; then
            exec uwsm stop
        fi
        exec hyprctl dispatch 'hl.dsp.exit()'
        ;;
    Suspend) exec systemctl suspend ;;
    Reboot) exec systemctl reboot ;;
    Shutdown) exec systemctl poweroff ;;
esac
