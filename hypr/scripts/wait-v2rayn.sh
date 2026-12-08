#!/bin/sh
# Проверяем HTTPS через локальный прокси. При одном лишь TUN используем системный маршрут.
config="${XDG_DATA_HOME:-$HOME/.local/share}/v2rayN/guiConfigs/guiNConfig.json"
while :; do
    route=$(jq -er '
        if .SystemProxyItem.SysProxyType == 1 then
            .Inbound[0].LocalPort | numbers | select(. > 0 and . <= 65535)
        elif .TunModeItem.EnableTun == true then "tun"
        else "off" end' "$config" 2>/dev/null) || route=pending

    case "$route" in
        off) exit 0 ;;
        pending) sleep 2; continue ;;
        tun) set -- --noproxy '*' ;;
        *) set -- --noproxy '' --proxy "http://127.0.0.1:$route" ;;
    esac
    status=$(curl -q -s --connect-timeout 3 --max-time 5 "$@" -o /dev/null \
        -w '%{http_code}' https://www.google.com/generate_204) && [ "$status" = 204 ] && exit 0
    sleep 2
done
