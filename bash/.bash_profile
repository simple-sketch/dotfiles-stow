# .bash_profile -- read once per login shell.
#
# Everything that belongs in the *environment* lives here rather than in
# .bashrc, because .bashrc runs again for every nested interactive shell
# (tmux panes, `bash` inside vim, foot windows spawned by sway).

# --- PATH ------------------------------------------------------------------
# Idempotent so re-sourcing this file cannot duplicate entries.
path_prepend() {
    [ -d "$1" ] || return 0
    case ":$PATH:" in
        *":$1:"*) ;;
        *) PATH="$1${PATH:+:$PATH}" ;;
    esac
}

path_prepend "$HOME/.local/bin"
unset -f path_prepend
export PATH

# --- XDG base directories --------------------------------------------------
# Set explicitly so tools that read them without applying the spec defaults
# still land in the right place.
export XDG_CONFIG_HOME="$HOME/.config"
export XDG_DATA_HOME="$HOME/.local/share"
export XDG_STATE_HOME="$HOME/.local/state"
export XDG_CACHE_HOME="$HOME/.cache"

# --- Preferred programs ----------------------------------------------------
export EDITOR=vim
export VISUAL=vim
export SUDO_EDITOR=vim # `sudo -e` / `sudoedit`
export PAGER=less
# Keep this command in sync with `set $browser` in the Sway config.
export BROWSER=firefox
# Default terminal for launchers that honour $TERMINAL (Noctalia, i3-sensible-terminal, etc.).
# Keep in sync with `set $term` in the Sway config.
export TERMINAL=foot

# -R keeps colour escapes, -F skips the pager for output shorter than a
# screen, -X stops less from wiping the screen when it exits.
export LESS='-R -F -X -i -M -j.5'
export LESSHISTFILE="$XDG_STATE_HOME/less_history"

# --- Wayland / sway session hints ------------------------------------------
# These are exported for every login shell, not just the tty1 branch below,
# so a session started some other way (a display manager, `sway` run by hand)
# gets the same environment.
#
# Not set on purpose: MOZ_ENABLE_WAYLAND (Firefox >= 121 is native Wayland by
# default), ELECTRON_OZONE_PLATFORM_HINT (Electron >= 38 defaults to auto) and
# GDK_BACKEND (GTK already prefers Wayland; forcing it globally breaks the odd
# X11-only GTK program).
export QT_QPA_PLATFORM='wayland;xcb' # Qt, with XWayland fallback
export QT_WAYLAND_DISABLE_WINDOWDECORATION=1
export _JAVA_AWT_WM_NONREPARENTING=1   # fixes blank JetBrains/Java windows
export XCURSOR_THEME=Bibata-Modern-Ice # System cursor theme
export XCURSOR_SIZE=24

# --- Interactive setup -----------------------------------------------------
# shellcheck source=.bashrc
[ -f "$HOME/.bashrc" ] && . "$HOME/.bashrc"

# --- sway autostart --------------------------------------------------------
if [ -z "$WAYLAND_DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ]; then
    export XDG_CURRENT_DESKTOP=sway
    export XDG_SESSION_DESKTOP=sway
    export XDG_SESSION_TYPE=wayland

    # Start Sway with its own session bus; audio is managed in the Sway config.
    # Keep startup errors in the log instead of losing them on tty1.
    mkdir -p "$XDG_STATE_HOME"
    # Keep the previous session's log; a failure here must not stop the login.
    mv -f "$XDG_STATE_HOME/sway.log" "$XDG_STATE_HOME/sway.log.1" 2>/dev/null || :
    if command -v sway >/dev/null && command -v dbus-run-session >/dev/null; then
        SECONDS=0
        dbus-run-session sway >"$XDG_STATE_HOME/sway.log" 2>&1 && exit
        # Stay logged in only if Sway failed at startup. After a later crash, log
        # out: an open shell here would get around the lock screen.
        [ "$SECONDS" -lt 10 ] || exit
    fi
    echo "Sway did not start; see $XDG_STATE_HOME/sway.log" >&2
fi
