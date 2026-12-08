#!/usr/bin/env bash
# Super+C. Esc сохраняет текущее содержимое буфера, включая изображения.
set -o pipefail
if pgrep -u "$UID" -x rofi >/dev/null; then
    pkill -u "$UID" -x rofi
    exit
fi

options=(-dmenu -i -p Clipboard)
theme="${XDG_CONFIG_HOME:-$HOME/.config}/rofi/config.rasi"
[[ ! -f "$theme" ]] || options+=(-theme "$theme")

selection=$(cliphist list | rofi "${options[@]}") || exit 0
[[ -n "$selection" ]] || exit 0
printf '%s\n' "$selection" | cliphist decode | wl-copy
