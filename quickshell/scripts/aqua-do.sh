#!/bin/sh
# Tell the running AQUA shell to do something, fast. Keyboard shortcuts use it:
#
#   aqua-do.sh aqua launcher
#   aqua-do.sh aqua volume 0.05
#   aqua-do.sh lock lock
#
# Same targets and functions as `qs -c aqua ipc call …`, without starting a
# whole Qt program for every key press (3 ms instead of 60 or more). It writes
# a line to a pipe in XDG_RUNTIME_DIR that the shell listens on, one pipe per
# Wayland display. Nobody listening: it goes the long way round, through qs.
# It prints nothing back; for answers, use `qs ipc`.
#
#   aqua-do.sh --listen       the shell's end (shell.qml runs it)
f="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/aqua-do.${WAYLAND_DISPLAY:-none}"

if [ "$1" = --listen ]; then
    # a listener left over from a crashed shell goes; a living shell's stays
    if read -r p 2>/dev/null < "$f.pid" && [ "$(readlink "/proc/$p/fd/0" 2>/dev/null)" = "$f" ]; then
        parent=$(sed -n 's/^PPid:[[:space:]]*//p' "/proc/$p/status" 2>/dev/null)
        case "$(cat "/proc/$parent/comm" 2>/dev/null)" in
            *qs*|*quickshell*) exit 3 ;;
        esac
        kill "$p" 2>/dev/null
    fi
    rm -f "$f" && mkfifo -m 600 "$f" || exit 1
    echo $$ > "$f.pid"
    # opened for reading and writing, so it never sees an end of file
    exec cat <>"$f"
fi

# read-write here too: opening it can't hang, even if the listener has just gone
if [ -p "$f" ] && read -r p 2>/dev/null < "$f.pid" && kill -0 "$p" 2>/dev/null; then
    { printf '%s\t' "$@"; echo; } 1<>"$f"
else
    exec qs -c aqua ipc call "$@"
fi
