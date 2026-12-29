#!/usr/bin/env bash
# Project AQUA — uninstaller. Undoes install.sh for the current user.
#
#   ./uninstall.sh            remove AQUA's links and put your old files back
#   ./uninstall.sh --dry-run  only say what it would do
#   ./uninstall.sh --purge    also delete AQUA's settings, wallpapers, sounds,
#                             gadgets and backups (~/.config/aqua, ~/.local/share/aqua…)
#
# What it does:
#   - removes every link install.sh made that points into this checkout
#   - puts back the oldest backed-up copy of each file it replaced
#     (~/.local/state/aqua/backup/<time>/, made by install.sh)
#   - takes AQUA's include out of your niri config (or restores
#     config.kdl.pre-aqua), and the mako override
#   - stops AQUA's shell
# The login screen is separate: sudo quickshell/scripts/aqua-greeter-install.sh --remove
# Packages are left installed. The checkout itself stays: delete it by hand.
set -euo pipefail

AQUA="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/aqua"
DRY=0; PURGE=0
for a in "$@"; do
  case "$a" in
    --dry-run|-n) DRY=1 ;;
    --purge) PURGE=1 ;;
    -h|--help) sed -n 2,17p "$0"; exit 0 ;;
    *) echo "unknown option $a" >&2; exit 1 ;;
  esac
done

say()  { printf '\033[1;36m  ◉\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m  !\033[0m %s\n' "$*"; }
run()  { if [ "$DRY" = 1 ]; then printf '      would: %s\n' "$*"; else "$@"; fi }
[ "$DRY" = 1 ] && say "Dry run: nothing is changed"

# 1. the shell
if [ "$DRY" = 0 ]; then qs -c aqua kill &>/dev/null || true; else say "would stop the AQUA shell"; fi

# 2. links into this checkout: everywhere install.sh puts them
say "Removing AQUA's links"
candidates=(
  "$CFG/quickshell/aqua" "$CFG/niri/aqua.kdl" "$DATA/aqua/sounds"
  "$CFG/kitty/kitty.conf" "$CFG/foot/foot.ini" "$CFG/cava/config" "$CFG/fuzzel/fuzzel.ini"
  "$CFG/swaylock/config" "$CFG/gtk-3.0/gtk.css" "$CFG/gtk-4.0/gtk.css"
  "$CFG/gtk-3.0/settings.ini" "$CFG/gtk-4.0/settings.ini" "$CFG/qt6ct/qt6ct.conf"
  "$CFG/Kvantum/AquaGlass"
)
for root in "$HOME/.mozilla/firefox" "$CFG/mozilla/firefox"; do
  [ -f "$root/profiles.ini" ] || continue
  while IFS= read -r p; do
    candidates+=("$root/$p/chrome/userChrome.css" "$root/$p/user.js" "$root/$p/chrome/userContent.css")
  done < <(sed -n 's/^Path=//p' "$root/profiles.ini")
done
removed=()
for f in "${candidates[@]}"; do
  [ -L "$f" ] || continue
  case "$(readlink -f "$f" 2>/dev/null || readlink "$f")" in
    "$AQUA"/*|"$DATA/aqua"/*) run rm "$f"; removed+=("$f"); [ "$DRY" = 1 ] || printf '      %s\n' "${f/#$HOME/\~}" ;;
  esac
done

# folders left empty by that (~/.config/cava…), not their parents
if [ "$DRY" = 0 ]; then for f in "${removed[@]}"; do rmdir "$(dirname "$f")" 2>/dev/null || true; done; fi

# 3. your files back: the oldest backup of each path is what you had before AQUA
if [ -d "$STATE/backup" ]; then
  say "Putting back the files AQUA replaced"
  declare -A seen=()
  while IFS= read -r stamp; do
    while IFS= read -r -d '' b; do
      rel="${b#"$STATE/backup/$stamp"}"
      [ -n "${seen[$rel]:-}" ] && continue
      seen[$rel]=1
      dest="$HOME$rel"
      gone=0; for r in "${removed[@]}"; do [ "$r" = "$dest" ] && gone=1; done
      if [ "$gone" = 0 ] && { [ -e "$dest" ] || [ -L "$dest" ]; }; then
        warn "${dest/#$HOME/\~} is there again; your old copy stays in $b"
        continue
      fi
      run mkdir -p "$(dirname "$dest")"
      run cp -a "$b" "$dest"
      [ "$DRY" = 1 ] || printf '      %s\n' "${dest/#$HOME/\~}"
    done < <(find "$STATE/backup/$stamp" \( -type f -o -type l \) -print0)
  done < <(ls -1 "$STATE/backup" | sort)
fi

# 4. niri
NIRI="$CFG/niri/config.kdl"
if [ -f "$NIRI" ] && grep -q 'include "./aqua.kdl"' "$NIRI"; then
  if [ -f "$NIRI.pre-aqua" ]; then
    say "niri: your config from before AQUA (config.kdl.pre-aqua); the one you had with AQUA is config.kdl.aqua-was-here"
    run cp "$NIRI" "$NIRI.aqua-was-here"
    run mv "$NIRI.pre-aqua" "$NIRI"
  elif cmp -s "$NIRI" "$AQUA/niri/config.kdl"; then
    warn "niri: config.kdl is AQUA's own and you had none before; left in place,"
    warn "but it includes aqua.kdl, which is gone. Replace it with niri's default:"
    warn "  cp /usr/share/doc/niri/default-config.kdl ~/.config/niri/config.kdl"
  else
    say "niri: taking the AQUA include out of config.kdl"
    run cp "$NIRI" "$NIRI.aqua-was-here"
    if [ "$DRY" = 0 ]; then
      sed -i '/^\/\/ Project AQUA$/d; /^include "\.\/aqua\.kdl"$/d' "$NIRI"
    fi
  fi
  # AQUA's shortcuts and generated rules: only if nothing else includes them
  for f in shortcuts.kdl aqua-rules.kdl aqua-outputs.kdl aqua-options.kdl; do
    [ -f "$CFG/niri/$f" ] && ! grep -q "include \"./$f\"" "$NIRI" 2>/dev/null \
      && say "niri: $f is AQUA's; left in $CFG/niri (delete it if you like)"
  done
  command -v niri &>/dev/null && [ "$DRY" = 0 ] && { niri validate -c "$NIRI" >/dev/null 2>&1 \
    && say "niri config validates" || warn "niri doesn't like the config now: check $NIRI"; }
fi

# 5. the mako override
MAKO="$DATA/dbus-1/services/fr.emersion.mako.service"
if [ -f "$MAKO" ] && grep -q "Added by AQUA" "$MAKO"; then
  say "Letting mako handle notifications again"
  run rm "$MAKO"
fi

# 6. settings gsettings changed: back to GNOME's defaults
if command -v gsettings &>/dev/null; then
  say "Desktop settings back to their defaults (icons, cursor, fonts)"
  for k in color-scheme icon-theme cursor-theme cursor-size font-name monospace-font-name accent-color; do
    run gsettings reset org.gnome.desktop.interface "$k" 2>/dev/null || true
  done
fi

# 7. what's left
if [ "$PURGE" = 1 ]; then
  say "Deleting AQUA's data (--purge)"
  shopt -s nullglob
  for d in "$CFG/aqua" "$DATA/aqua" "$STATE" "$DATA/icons/Aqua" \
           "$DATA"/themes/AquaLook-* "$CFG"/Kvantum/AquaLook-* \
           "$CFG/kitty/aqua-look.conf" "$CFG/foot/aqua-look.ini" "$CFG/niri/aqua-rules.kdl" "$CFG/niri/aqua-outputs.kdl" "$CFG/niri/aqua-outputs.kdl.prev" "$CFG/niri/aqua-options.kdl"; do
    [ -e "$d" ] && { run rm -rf "$d"; [ "$DRY" = 1 ] || printf '      %s\n' "${d/#$HOME/\~}"; }
  done
  # kvantum.kvconfig: AQUA's (it names AquaGlass) goes, a backed-up one came back above
  KV="$CFG/Kvantum/kvantum.kvconfig"
  [ -f "$KV" ] && grep -q "AquaGlass\|AquaLook" "$KV" && { run rm "$KV"; [ "$DRY" = 1 ] || printf '      %s\n' "${KV/#$HOME/\~}"; }
  shopt -u nullglob
else
  say "Kept: your AQUA settings ($CFG/aqua), wallpapers ($DATA/aqua) and backups ($STATE)."
  say "      ./uninstall.sh --purge deletes them."
fi
[ -x /usr/local/bin/aqua-greeter ] && warn "The login screen is still AQUA's: sudo $AQUA/quickshell/scripts/aqua-greeter-install.sh --remove"
ls "${XDG_CACHE_HOME:-$HOME/.cache}"/aqua/build/*.files &>/dev/null && warn "Quickshell/niri built from source are still in /usr/local (niri is your desktop: remove it only after switching): $AQUA/scripts/aqua-build.sh --uninstall"
say "Done. Log out and back in. The AQUA folder ($AQUA) can be deleted."
