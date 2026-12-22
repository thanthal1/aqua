#!/usr/bin/env bash
# Project AQUA — installer.
#
# Puts every piece of the AQUA desktop in place for the current user.
# Idempotent: run it again after a `git pull` and it only fixes what moved.
# Anything it would replace is first moved to
#   ~/.local/state/aqua/backup/<timestamp>/
#
#   ./install.sh               configs, sounds, cursors, shaders, wallpapers
#   ./install.sh --packages    also pacman-install the dependencies (sudo)
#   ./install.sh --start       also (re)start the shell in the running niri
#   ./install.sh --greeter     also make the lock screen the login screen
#                              (greetd; sudo). Again after updating, to update it
set -euo pipefail

AQUA="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/aqua"
BACKUP="$STATE/backup/$(date +%Y%m%d-%H%M%S)"
WANT_PKGS=0; WANT_START=0; WANT_GREETER=0
for a in "$@"; do
  case "$a" in
    --packages) WANT_PKGS=1 ;;
    --start) WANT_START=1 ;;
    --greeter) WANT_GREETER=1 ;;
    -h|--help) sed -n 2,15p "$0"; exit 0 ;;
  esac
done

say()  { printf '\033[1;36m  ◉\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m  !\033[0m %s\n' "$*"; }

# link SRC DEST — symlink DEST -> SRC, backing up whatever was there.
link() {
  local src="$1" dest="$2"
  mkdir -p "$(dirname "$dest")"
  if [ -L "$dest" ] && [ "$(readlink -f "$dest")" = "$(readlink -f "$src")" ]; then return; fi
  if [ -e "$dest" ] || [ -L "$dest" ]; then
    mkdir -p "$BACKUP$(dirname "${dest#$HOME}")"
    mv "$dest" "$BACKUP${dest#$HOME}"
  fi
  ln -s "$src" "$dest"
}

# All from Arch's own repos (core/extra). The shell runtime is upstream
# Quickshell; the noctalia-qs fork (CachyOS) provides `quickshell` too, so
# either satisfies it.
PKGS=(
  niri quickshell xdg-desktop-portal-gnome
  qt6-declarative qt6-multimedia qt6-shadertools qt6-5compat
  pipewire wireplumber sof-firmware brightnessctl playerctl networkmanager bluez bluez-utils
  upower power-profiles-daemon libnotify wl-clipboard grim wf-recorder ffmpeg wlsunset
  imagemagick python-numpy python-gobject xdg-utils curl xorg-xcursorgen librsvg
  kitty foot fuzzel swaylock cava mpv
  papirus-icon-theme qt6ct kvantum
  ttf-opensans ttf-nunito ttf-jetbrains-mono-nerd noto-fonts-emoji
)

# ── 1. packages ──────────────────────────────────────────────────────────
if [ "$WANT_PKGS" = 1 ]; then
  say "Installing packages"
  # pacman -T lists what isn't installed, counting what other packages provide
  mapfile -t missing < <(pacman -T "${PKGS[@]}" || true)
  if [ "${#missing[@]}" -gt 0 ]; then
    say "Installing: ${missing[*]}"
    if ! sudo pacman -S --needed --noconfirm "${missing[@]}"; then
      warn "pacman couldn't install them. Nothing else was changed."
      warn "Fix that (pacman -Syu first is often it), then run ./install.sh --packages again."
      exit 1
    fi
  fi
  systemctl is-enabled power-profiles-daemon &>/dev/null || sudo systemctl enable --now power-profiles-daemon || true
  # Bluetooth: the daemon, and the radio many laptops boot soft-blocked
  systemctl is-enabled bluetooth &>/dev/null || sudo systemctl enable --now bluetooth || true
  command -v rfkill &>/dev/null && sudo rfkill unblock bluetooth || true
fi

if command -v pacman &>/dev/null; then
  mapfile -t still < <(pacman -T "${PKGS[@]}" || true)
  [ "${#still[@]}" -gt 0 ] && warn "Not installed yet: ${still[*]}  (./install.sh --packages installs them)"
fi
command -v qs &>/dev/null || { warn "There's no Quickshell (qs): run ./install.sh --packages"; }

# ── 2. the shell ─────────────────────────────────────────────────────────
say "Quickshell config → $CFG/quickshell/aqua"
link "$AQUA/quickshell" "$CFG/quickshell/aqua"

# AQUA is the notification server. If mako can be D-Bus-activated, a
# notification sent while the shell restarts starts mako in its place, and
# mako keeps the name. A user-level service file of the same name wins.
if [ -f /usr/share/dbus-1/services/fr.emersion.mako.service ]; then
  say "Keeping mako from taking over notifications"
  mkdir -p "$DATA/dbus-1/services"
  printf '%s\n' "# Added by AQUA: AQUA's shell is the notification server. Delete to undo." \
    "[D-BUS Service]" "Name=org.freedesktop.Notifications" "Exec=/bin/false" \
    > "$DATA/dbus-1/services/fr.emersion.mako.service"
fi

say "Compiling shaders"
# qsb's home differs by distro (Arch /usr/lib/qt6, Fedora /usr/lib64/qt6, Debian /usr/lib/<arch>/qt6)
QSB="$(command -v qsb || command -v qsb-qt6 || ls /usr/lib/qt6/bin/qsb /usr/lib64/qt6/bin/qsb /usr/lib/*/qt6/bin/qsb /usr/libexec/qt6/qsb 2>/dev/null | head -1 || true)"
[ -n "$QSB" ] || { warn "qsb (Qt Shader Tools) isn't installed: the shaders can't be built"; QSB=false; }
for f in "$AQUA"/quickshell/*/shaders/*.frag; do
  [ -e "$f" ] && [ "$QSB" != false ] || continue
  if [ ! -f "$f.qsb" ] || [ "$f" -nt "$f.qsb" ]; then
    "$QSB" --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "$f.qsb" "$f"
  fi
done

# ── 3. niri ──────────────────────────────────────────────────────────────
say "niri: aqua.kdl include"
link "$AQUA/niri/aqua.kdl" "$CFG/niri/aqua.kdl"
# window rules the shell generates from settings (Control Center → Windows);
# aqua.kdl includes it, so it has to exist before niri reads the config
[ -f "$CFG/niri/aqua-rules.kdl" ] || printf '// generated by AQUA from ~/.config/aqua/settings.json\n' > "$CFG/niri/aqua-rules.kdl"
[ -f "$CFG/niri/aqua-outputs.kdl" ] || printf '// generated by AQUA from ~/.config/aqua/settings.json\n' > "$CFG/niri/aqua-outputs.kdl"
if [ ! -f "$CFG/niri/config.kdl" ]; then
  cp "$AQUA/niri/config.kdl" "$CFG/niri/config.kdl"
  # every shortcut lives here (Settings › Shortcuts edits it); an existing
  # config's own binds move in the first time that page opens
  [ -f "$CFG/niri/shortcuts.kdl" ] || cp "$AQUA/niri/shortcuts.kdl" "$CFG/niri/shortcuts.kdl"
elif ! grep -q 'include "./aqua.kdl"' "$CFG/niri/config.kdl"; then
  cp "$CFG/niri/config.kdl" "$CFG/niri/config.kdl.pre-aqua"
  printf '\n// Project AQUA\ninclude "./aqua.kdl"\n' >> "$CFG/niri/config.kdl"
  warn "Appended the AQUA include to your niri config (old copy: config.kdl.pre-aqua)."
  warn "Your own binds still win; see aqua/niri/config.kdl for AQUA's keybinds."
fi
command -v niri &>/dev/null && niri validate -c "$CFG/niri/config.kdl" >/dev/null && say "niri config validates"

# ── 4. sounds ────────────────────────────────────────────────────────────
say "Sounds"
if [ ! -f "$AQUA/sounds/wav/notify.wav" ] || [ "$AQUA/sounds/generate.py" -nt "$AQUA/sounds/wav/notify.wav" ]; then
  python3 "$AQUA/sounds/generate.py"
fi
link "$AQUA/sounds/wav" "$DATA/aqua/sounds"

# ── 5. cursor ────────────────────────────────────────────────────────────
say "Aqua cursor theme"
bash "$AQUA/core/cursors/build.sh" >/dev/null

# ── 6. wallpapers ────────────────────────────────────────────────────────
# Your own photos are not in git (their licences are your call): drop them in ~/.local/share/aqua/wallpapers/src/<name>.jpg and they're graded
# into dawn/day/golden/dusk/night here.
say "Wallpapers"
mkdir -p "$DATA/aqua/wallpapers/src"
# a first install gets the two photos AQUA ships with (wallpapers/bundled/CREDITS.md)
if ! ls "$DATA"/aqua/wallpapers/*/day.jpg &>/dev/null && ! ls "$DATA"/aqua/wallpapers/src/* &>/dev/null; then
  cp -n "$AQUA"/wallpapers/bundled/*.jpg "$DATA/aqua/wallpapers/src/"
  say "Added AQUA's two bundled wallpapers (more: Settings › Appearance › Wallpaper)"
fi
for src in "$DATA"/aqua/wallpapers/src/*.{jpg,jpeg,png,webp}; do
  [ -e "$src" ] || continue
  name="$(basename "${src%.*}")"
  out="$DATA/aqua/wallpapers/$name"
  if [ ! -f "$out/night.jpg" ] || [ "$src" -nt "$out/night.jpg" ]; then
    bash "$AQUA/wallpapers/process.sh" "$src" "$name"
  fi
  [ -f "$out/meta.json" ] || { [ -f "$AQUA/wallpapers/meta/$name.json" ] && cp "$AQUA/wallpapers/meta/$name.json" "$out/meta.json"; } || true
done
ls "$DATA"/aqua/wallpapers/*/day.jpg &>/dev/null || warn "No wallpapers yet: put a photo in $DATA/aqua/wallpapers/src/ and re-run."

# ── 7. apps ──────────────────────────────────────────────────────────────
say "App themes"
link "$AQUA/apps/kitty/kitty.conf"    "$CFG/kitty/kitty.conf"
link "$AQUA/apps/foot/foot.ini"       "$CFG/foot/foot.ini"
link "$AQUA/apps/cava/config"         "$CFG/cava/config"
link "$AQUA/apps/fuzzel/fuzzel.ini"   "$CFG/fuzzel/fuzzel.ini"
link "$AQUA/apps/swaylock/config"     "$CFG/swaylock/config"
link "$AQUA/apps/gtk/gtk-3.0.css"     "$CFG/gtk-3.0/gtk.css"
link "$AQUA/apps/gtk/gtk-4.0.css"     "$CFG/gtk-4.0/gtk.css"
link "$AQUA/apps/gtk/settings.ini"    "$CFG/gtk-3.0/settings.ini"
link "$AQUA/apps/gtk/settings.ini"    "$CFG/gtk-4.0/settings.ini"
link "$AQUA/apps/qt6ct/qt6ct.conf"    "$CFG/qt6ct/qt6ct.conf"
link "$AQUA/apps/kvantum/AquaGlass"   "$CFG/Kvantum/AquaGlass"
# kvantum.kvconfig belongs to the Aqua look (per-app Qt themes), so it is a
# real file the shell rewrites; only place the default when there is none
[ -e "$CFG/Kvantum/kvantum.kvconfig" ] || cp "$AQUA/apps/kvantum/kvantum.kvconfig" "$CFG/Kvantum/kvantum.kvconfig"

# Firefox: every profile under ~/.mozilla or ~/.config/mozilla
for root in "$HOME/.mozilla/firefox" "$CFG/mozilla/firefox"; do
  [ -f "$root/profiles.ini" ] || continue
  while IFS= read -r p; do
    [ -d "$root/$p" ] || continue
    link "$AQUA/apps/firefox/userChrome.css" "$root/$p/chrome/userChrome.css"
    link "$AQUA/apps/firefox/user.js"        "$root/$p/user.js"
    say "Firefox profile $p themed"
  done < <(sed -n 's/^Path=//p' "$root/profiles.ini")
done

if command -v gsettings &>/dev/null; then
  gsettings set org.gnome.desktop.interface color-scheme prefer-dark
  gsettings set org.gnome.desktop.interface icon-theme Papirus-Dark
  gsettings set org.gnome.desktop.interface cursor-theme Aqua
  gsettings set org.gnome.desktop.interface cursor-size 28
  gsettings set org.gnome.desktop.interface font-name "Open Sans 11"
  gsettings set org.gnome.desktop.interface monospace-font-name "JetBrainsMono Nerd Font 11"
  gsettings set org.gnome.desktop.interface accent-color blue 2>/dev/null || true
fi

# ── 8. settings ──────────────────────────────────────────────────────────
mkdir -p "$CFG/aqua" "$STATE"
[ -f "$CFG/aqua/settings.json" ] || cp "$AQUA/core/settings.default.json" "$CFG/aqua/settings.json"
# example custom gadgets for the Gadget Studio's library (never overwrites yours)
mkdir -p "$CFG/aqua/gadgets"
cp -n "$AQUA"/gadgets/*.json "$CFG/aqua/gadgets/" 2>/dev/null || true

# the Aqua look inside apps: per-palette GTK and Kvantum themes, Firefox page
# tint, terminal colours (all off until an app's look is switched on)
python3 -I "$AQUA/quickshell/scripts/aqua-look.py" --quiet || true

# the login screen: AQUA's lock screen, run by greetd (sudo)
if [ "$WANT_GREETER" = 1 ]; then
  say "Login screen (sudo)"
  sudo "$AQUA/quickshell/scripts/aqua-greeter-install.sh" "$USER" || warn "The login screen wasn't set up"
elif [ -x /usr/local/bin/aqua-greeter ]; then
  say "The login screen runs its own copy of the shell: ./install.sh --greeter updates it"
fi

# ── 9. go ────────────────────────────────────────────────────────────────
if [ "$WANT_START" = 1 ] && [ -n "${NIRI_SOCKET:-}" ]; then
  say "Starting the shell"
  pkill -f "qs -c noctalia-shell" 2>/dev/null || true
  qs -c aqua kill &>/dev/null || true
  qs -c aqua -d &>/dev/null
fi
say "Done. Log out and pick niri, or run:  qs -c aqua -d"
[ -d "$BACKUP" ] && say "Replaced files were saved in $BACKUP"
exit 0
