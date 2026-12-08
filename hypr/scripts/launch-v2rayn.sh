#!/bin/sh
app=$1
shift
case "$app" in
    codex|chatgpt) ;;
    *) exit 2 ;;
esac
config="${XDG_DATA_HOME:-$HOME/.local/share}/v2rayN/guiConfigs/guiNConfig.json"
port=$(jq -er 'select(.SystemProxyItem.SysProxyType == 1) | .Inbound[0].LocalPort | numbers | select(. > 0 and . <= 65535)' "$config") || exec "/usr/bin/$app" "$@"

proxy="http://127.0.0.1:$port"
export http_proxy="$proxy" https_proxy="$proxy" all_proxy="$proxy"
export HTTP_PROXY="$proxy" HTTPS_PROXY="$proxy" ALL_PROXY="$proxy"
export no_proxy="localhost,127.0.0.1,::1" NO_PROXY="localhost,127.0.0.1,::1"
case "$app" in
    codex) exec /usr/bin/codex --no-daemon "$@" ;;
    chatgpt) exec /usr/bin/chatgpt --proxy-server="$proxy" "$@" ;;
esac
