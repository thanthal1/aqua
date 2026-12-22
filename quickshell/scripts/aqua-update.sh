#!/usr/bin/env bash
# AQUA's updater. Your desktop runs straight from the git checkout, so an
# update is: move the checkout to a newer version, re-run install.sh, restart
# the shell. If installing fails, it moves back.
#
#   aqua-update.sh --check        print {"channel","current","latest","update","dirty","previous"} as JSON
#   aqua-update.sh                update on your channel
#   aqua-update.sh --rollback     back to the version before the last update
#   aqua-update.sh --channel release|main
#
# Channels:
#   release  (the default) only tagged releases, v0.1.0, v0.2.0…: the
#            checkout sits on the newest tag. A bad push to main never
#            reaches you.
#   main     every commit on main, for whoever develops AQUA.
# A checkout with local changes is never touched; commit or stash them first.
set -uo pipefail

REPO="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../.." && pwd)"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/aqua"
LOG="$STATE/update.log"
mkdir -p "$STATE"
git() { command git -C "$REPO" "$@"; }

channel() {
  if [ -f "$STATE/channel" ]; then cat "$STATE/channel"
  elif git symbolic-ref -q HEAD >/dev/null; then echo main      # a branch: someone developing
  else echo release; fi
}
latest_tag() { git tag -l 'v[0-9]*' --sort=-v:refname | head -1; }
current() { git describe --tags --always --dirty 2>/dev/null || git rev-parse --short HEAD; }
dirty() { [ -n "$(git status --porcelain --untracked-files=no)" ]; }
notify() { command -v notify-send >/dev/null && notify-send -a AQUA -i system-software-update "$@" || true; }

fetch() { git fetch --quiet --tags --prune origin 2>>"$LOG"; }

check() {
  fetch
  local ch cur lat upd=false
  ch="$(channel)"; cur="$(current)"
  if [ "$ch" = release ]; then
    lat="$(latest_tag)"
    # newer means: a release that isn't this commit and isn't behind it
    [ -n "$lat" ] && [ "$(git rev-parse "$lat^{commit}")" != "$(git rev-parse HEAD)" ] \
      && ! git merge-base --is-ancestor "$lat" HEAD 2>/dev/null && upd=true
  else
    local br; br="$(git symbolic-ref --short -q HEAD || echo main)"
    lat="$(git rev-parse --short "origin/$br" 2>/dev/null || echo "")"
    [ -n "$lat" ] && [ "$(git rev-list --count "HEAD..origin/$br" 2>/dev/null || echo 0)" -gt 0 ] && upd=true
  fi
  local d=false p=false; dirty && d=true; [ -f "$STATE/previous" ] && p=true
  printf '{"channel":"%s","current":"%s","latest":"%s","update":%s,"dirty":%s,"previous":%s}\n' "$ch" "$cur" "$lat" "$upd" "$d" "$p"
}

reinstall() { bash "$REPO/install.sh" >"$STATE/last-install.log" 2>&1; local r=$?; cat "$STATE/last-install.log" >>"$LOG"; return $r; }
restart_shell() {
  [ -n "${NIRI_SOCKET:-}" ] || return 0
  # never under a locked screen: the lock lives in the shell, and niri would
  # keep the session locked with nothing left to unlock it. The running shell
  # restarts itself once you unlock (services/Updates.qml).
  if [ "$(qs -c aqua ipc call lock isLocked 2>/dev/null)" = true ]; then
    echo "restart-pending: the shell restarts when you unlock"
    return 0
  fi
  # on its own, so stopping the shell doesn't stop this
  setsid -f sh -c 'qs -c aqua kill >/dev/null 2>&1; sleep 1; qs -c aqua -d >/dev/null 2>&1' </dev/null >/dev/null 2>&1
}

update() {
  echo "── $(date '+%F %T') update ($(channel)) from $(current)" >>"$LOG"
  if dirty; then
    echo "The AQUA checkout has local changes; not updating. (git -C $REPO status)" | tee -a "$LOG" >&2
    notify "AQUA wasn't updated" "Your copy has changes of its own. Commit or stash them, then update."
    exit 2
  fi
  fetch || { notify "AQUA couldn't check for updates" "No connection to GitHub?"; exit 1; }
  local prev target
  prev="$(git rev-parse HEAD)"
  if [ "$(channel)" = release ]; then
    target="$(latest_tag)"
    [ -n "$target" ] || { echo "No releases yet." >&2; exit 1; }
    git -c advice.detachedHead=false checkout --quiet "$target" 2>>"$LOG" || { notify "AQUA wasn't updated" "Couldn't switch to $target."; exit 1; }
  else
    git pull --quiet --ff-only 2>>"$LOG" || { notify "AQUA wasn't updated" "Couldn't fast-forward main."; exit 1; }
    target="$(current)"
  fi
  if [ "$(git rev-parse HEAD)" = "$prev" ]; then echo "Already up to date ($(current))."; exit 0; fi
  echo "$prev" > "$STATE/previous"
  if ! reinstall; then
    echo "install.sh failed on $target; going back" >>"$LOG"
    git -c advice.detachedHead=false checkout --quiet "$prev" 2>>"$LOG"; reinstall
    echo "$target failed to install; back on $(current). Details: $LOG" >&2
    notify -u critical "AQUA's update failed" "It's back on the version you had. Details: $LOG"
    exit 1
  fi
  local extra=""
  [ -x /usr/local/bin/aqua-greeter ] && extra=" The login screen updates with: ./install.sh --greeter"
  command -v pacman >/dev/null && grep -q "Not installed yet" "$STATE/last-install.log" && extra="$extra Some new packages are needed: ./install.sh --packages"
  echo "Updated to $(current).$extra"
  notify "AQUA updated to $(current)" "The shell restarts now.$extra"
  restart_shell
}

rollback() {
  [ -f "$STATE/previous" ] || { echo "Nothing to go back to." >&2; exit 1; }
  dirty && { echo "Local changes; not touching the checkout." >&2; exit 2; }
  local prev; prev="$(cat "$STATE/previous")"
  echo "$(git rev-parse HEAD)" > "$STATE/previous"
  git -c advice.detachedHead=false checkout --quiet "$prev" && reinstall
  echo "Back on $(current)."
  notify "AQUA is back on $(current)" ""
  restart_shell
}

case "${1:-}" in
  --check) check ;;
  --rollback) rollback ;;
  --channel)
    case "${2:-}" in release|main) echo "$2" > "$STATE/channel"; echo "Channel: $2" ;;
      *) echo "--channel release|main" >&2; exit 1 ;; esac ;;
  ""|--update) update ;;
  -h|--help) sed -n 2,18p "$0" ;;
  *) echo "unknown option $1 (see --help)" >&2; exit 1 ;;
esac
