#!/bin/sh
exec python3 "$(dirname -- "$0")/wize_openvpn.py" toggle
