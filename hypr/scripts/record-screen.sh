#!/usr/bin/env bash
# Super+Alt+R пишет весь экран, Super+Alt+S открывает выбор области.
set -eu

is_recording() { pgrep -u "$UID" -x wf-recorder >/dev/null; }
notify_recording() {
    hyprctl notify -1 3000 'rgb(ee4444)' "  $1 — $2" >/dev/null 2>&1 || true
}

mode=${1:-toggle}
case "$mode" in
    status) if is_recording; then echo recording; else echo idle; fi; exit ;;
    toggle|region) ;;
    *) exit 2 ;;
esac
video_dir=$(xdg-user-dir VIDEOS)
if is_recording; then
    pkill -INT -u "$UID" -x wf-recorder
    notify_recording "Recording stopped" "Saved to ${video_dir/#$HOME/\~}"
    exit
fi

command -v wf-recorder >/dev/null
geometry=()
if [[ "$mode" == region ]]; then
    area=$(slurp) || exit 0
    [[ -n "$area" ]] || exit 0
    geometry=(-g "$area")
fi
mkdir -p -- "$video_dir"
filename="rec_$(date +%F_%H-%M-%S).mp4"
wf-recorder "${geometry[@]}" -f "$video_dir/$filename" >/dev/null 2>&1 &
disown
notify_recording 'Recording…' "→ ${video_dir/#$HOME/\~}/$filename"
