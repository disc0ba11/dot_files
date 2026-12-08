#!/bin/sh
exec "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/launch-v2rayn.sh" codex \
    -c 'sandbox_mode="workspace-write"' -c 'approval_policy="on-request"' "$@"
