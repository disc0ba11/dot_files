#!/usr/bin/env bash
# Запускается при входе. Пустой результат hyprctl означает, что ошибок нет.
errors=$(hyprctl configerrors) || exit 1
[[ "$errors" =~ [^[:space:]] && "$errors" != *"no errors"* ]] || exit 0
printf '%s\n' "$errors" >&2
hyprctl notify 3 8000 'rgb(ff5555)' "Hyprland config errors — run 'hyprctl configerrors'" >/dev/null
exit 1
