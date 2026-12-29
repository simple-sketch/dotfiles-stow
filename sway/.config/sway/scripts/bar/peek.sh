#!/bin/sh
# Show the Noctalia bar briefly, then hand it back to auto-hide, which keeps
# it open while the pointer is on it. Usage: peek.sh [seconds]
# If the bar is already visible, close it at once, even under the pointer.
stamp="${XDG_RUNTIME_DIR:-/tmp}/noctalia-bar-peek"

# Serialize presses so an old countdown cannot close a newly opened bar.
exec 9>"$stamp.lock" || exit 1
flock 9
# Claiming the stamp cancels the countdown of any earlier press.
echo "$$" >"$stamp" || exit 1

if noctalia msg status | grep -q '"barVisible": true'; then
    # Auto-hide must be on before hiding, or the screen edge stops revealing it.
    noctalia msg bar-auto-hide-set on >/dev/null
    exec noctalia msg bar-hide >/dev/null
fi

noctalia msg bar-show >/dev/null || exit 1
flock -u 9
sleep "${1:-3}"
flock 9
[ "$(cat "$stamp")" = "$$" ] || exit 0
exec noctalia msg bar-auto-hide-set on >/dev/null
