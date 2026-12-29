#!/bin/sh
# Show the Noctalia bar briefly, then hand it back to auto-hide, which keeps
# it open while the pointer is on it. Usage: peek.sh [seconds]
# Pressing again restarts the countdown.
stamp="${XDG_RUNTIME_DIR:-/tmp}/noctalia-bar-peek"
echo "$$" >"$stamp"
noctalia msg bar-show >/dev/null || exit 1
sleep "${1:-3}"
# A newer press owns the countdown now.
[ "$(cat "$stamp")" = "$$" ] || exit 0
exec noctalia msg bar-auto-hide-set on >/dev/null
