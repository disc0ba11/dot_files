#!/bin/sh
# Run sudo on the panel's own TTY. Kitty's exit status describes the
# terminal process, so report the command's status separately.
set -eu
[ "$#" -gt 0 ] || { echo "Usage: codex-sudo.sh [SUDO_OPTIONS] COMMAND [ARG ...] | -v" >&2; exit 2; }
panel_dir=$(mktemp -d "${XDG_RUNTIME_DIR:-/tmp}/codex-sudo.XXXXXXXX")
trap 'rm -rf -- "$panel_dir"' EXIT
output=$(hyprctl -j monitors 2>/dev/null | jq -er '.[] | select(.focused) | .name' 2>/dev/null) || output=
set -- bash -c '
    result=$1
    shift
    printf "Команда: sudo"
    printf " %q" "$@"
    printf "\n\n"
    sudo "$@"
    code=$?
    printf "%d\n" "$code" > "$result"
' codex-sudo "$panel_dir/status" "$@"
if [ -n "$output" ]; then
    set -- -o "output_name=$output" "$@"
fi
kitten quick-access-terminal --config=NONE --instance-group "${panel_dir##*/}" \
    -o edge=center-sized -o columns=64 -o lines=9 -o app_id=codex-sudo "$@"
if [ ! -s "$panel_dir/status" ]; then
    echo "Окно sudo закрылось до получения результата команды." >&2
    exit 1
fi
read -r code < "$panel_dir/status"
exit "$code"
