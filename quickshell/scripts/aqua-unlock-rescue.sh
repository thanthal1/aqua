#!/usr/bin/env bash
# Stuck on a locked screen that won't take your password, or a blank one
# because AQUA's shell crashed while locked? niri keeps the session locked
# (that's the point of a lock), but lets a new screen locker take over.
#
# From another TTY (Ctrl+Alt+F3), log in as yourself and run:
#   ~/aqua/quickshell/scripts/aqua-unlock-rescue.sh
# then go back to niri (Ctrl+Alt+F2, or F1) and type your password into
# swaylock. If your right password is refused, three wrong tries in a row
# locked the account for 10 minutes (Arch's pam_faillock): wait, or run
#   sudo faillock --user "$USER" --reset
set -u
sock=$(ls -t /run/user/"$(id -u)"/niri.*.sock 2>/dev/null | head -1)
[ -n "$sock" ] || { echo "No niri session of yours is running." >&2; exit 1; }
command -v swaylock >/dev/null || { echo "swaylock isn't installed: sudo pacman -S swaylock" >&2; exit 1; }
NIRI_SOCKET=$sock niri msg action spawn -- swaylock -f
echo "swaylock is up on niri: switch back to it and type your password."
# AQUA's shell, if it died, comes back too (it starts unlocked, behind swaylock)
pgrep -u "$(id -u)" -f "qs -c aqua" >/dev/null || NIRI_SOCKET=$sock niri msg action spawn -- qs -c aqua -d
