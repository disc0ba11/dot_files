#!/usr/bin/env bash
# Переключатель и JSON для custom/sunset. Сигнал 8 перечитывает модуль Waybar.
set -eu

running() { pgrep -u "$(id -u)" -x hyprsunset >/dev/null; }
refresh() { pkill -RTMIN+8 -u "$(id -u)" -x waybar 2>/dev/null || true; }

mode=${1:-toggle}
if ! command -v hyprsunset >/dev/null; then
    [[ "$mode" == status && "${2:-}" == --waybar ]] && exit 0
    exit 1
fi
if running; then state=on; opposite=off; else state=off; opposite=on; fi

case "$mode" in
    status)
        if [[ "${2:-}" == --waybar ]]; then
            printf '{"text":"󰖔","class":"%s","tooltip":"night light %s — click to turn %s"}\n' "$state" "$state" "$opposite"
        else
            printf '%s\n' "$state"
        fi
        exit 0 ;;
    toggle) mode=$opposite ;;
    on|off) ;;
    *) exit 2 ;;
esac
[[ "$state" != "$mode" ]] || exit 0

if [[ "$mode" == on ]]; then
    setsid -f hyprsunset </dev/null >/dev/null 2>&1
else
    hyprctl hyprsunset identity >/dev/null 2>&1 || true
    pkill -u "$(id -u)" -x hyprsunset || true
    for ((n=0; n<40; n++)); do
        running || break
        sleep 0.05
    done
    if running; then exit 1; fi
fi
refresh
