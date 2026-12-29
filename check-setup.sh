#!/bin/sh

# Check that the linked dotfiles work; changes nothing. void-setup-elogind's
# check.sh runs this. Exits 1 if a check fails.
#   ./check-setup.sh install  what Sway needs to start
#   ./check-setup.sh          the apps too

case ${1:-all} in
    install | all) mode=${1:-all} ;;
    *)
        echo "usage: $0 [install|all]" >&2
        exit 2
        ;;
esac

failed=0
# expect DESCRIPTION COMMAND...: ok when the command succeeds.
expect() {
    desc=$1
    shift
    if "$@" >/dev/null 2>&1; then
        printf '  ok    %s\n' "$desc"
    else
        printf '  FAIL  %s\n' "$desc"
        failed=1
    fi
}
# expect_after_restart DESCRIPTION COMMAND...: like expect, but only warns,
# because a fresh install fails it until the next boot.
expect_after_restart() {
    desc=$1
    shift
    if "$@" >/dev/null 2>&1; then
        printf '  ok    %s\n' "$desc"
    else
        printf '  WARN  %s: restart needed\n' "$desc"
    fi
}

audio=$HOME/.config/sway/audio-services
expect ".bash_profile starts Sway" grep -Eq \
    '^[[:space:]]*dbus-run-session[[:space:]]+sway([[:space:]]|$)' "$HOME/.bash_profile"
expect "Sway starts the audio services" grep -Eq \
    '^[[:space:]]*exec[[:space:]].*runsvdir[[:space:]].*/sway/audio-services/?(["[:space:]]|$)' "$HOME/.config/sway/config"
for s in pipewire wireplumber pipewire-pulse; do
    expect "audio service $s executable" test -x "$audio/$s/run"
    # Only a Sway session runs them.
    [ -z "${WAYLAND_DISPLAY:-}" ] ||
        expect "audio service $s running" sh -c 'sv status "$1" | grep -q "^run:"' sh "$audio/$s"
done

if [ "$mode" = all ]; then
    # mpv.conf loads uosc and its fonts from the package's paths.
    expect "mpv loads uosc" grep -qx 'script=/usr/share/mpv/scripts/uosc' "$HOME/.config/mpv/mpv.conf"
    for f in main.lua storyboard.lua thumbfast.lua; do
        expect "mpv thumbfast/$f" test -f "$HOME/.config/mpv/scripts/thumbfast/$f"
    done
    for f in scripts/uosc/main.lua fonts/uosc_icons.otf fonts/uosc_textures.ttf; do
        expect "/usr/share/mpv/$f" test -f "/usr/share/mpv/$f"
    done
    # Without the smart-enter plugin, Enter and l do nothing in yazi.
    expect "yazi smart-enter plugin" test -f "$HOME/.config/yazi/plugins/smart-enter.yazi/main.lua"
    # The buku package links the database file; fzbuku needs buku, fzf, and jq.
    db=$HOME/.local/share/buku/bookmarks.db
    expect "buku database linked" sh -c '[ -L "$1" ] && [ -s "$1" ]' sh "$db"
    expect "buku opens the database" sh -c 'buku --nostdin -p -j | jq -e "type == \"array\""'
    expect "fzbuku on PATH" sh -c 'command -v fzbuku'
    # Noctalia sets external monitor brightness with ddcutil, which needs i2c-dev.
    # The ddcutil package lists the module, but Void loads it only at boot.
    expect "ddcutil on PATH" sh -c 'command -v ddcutil'
    expect "i2c-dev set to load at boot" grep -rqsx --include='*.conf' 'i2c[-_]dev' \
        /etc/modules-load.d /usr/lib/modules-load.d
    expect_after_restart "i2c-dev loaded (external monitor brightness)" test -d /sys/module/i2c_dev
fi

exit "$failed"
