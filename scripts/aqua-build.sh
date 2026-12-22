#!/usr/bin/env bash
# Build Quickshell and/or niri from source, for distros that don't package
# them (Debian, Ubuntu, older Fedora). install.sh --packages runs this when
# it has to; you can too:
#
#   scripts/aqua-build.sh quickshell niri      build and install to /usr/local (sudo)
#   scripts/aqua-build.sh --uninstall          remove what it installed
#
# Pinned releases (the ones AQUA is tested with). Sources and build trees stay
# in ~/.cache/aqua/build; the list of installed files is kept there for
# --uninstall. Quickshell uses private Qt APIs: after your distro updates Qt,
# run this again or it may crash.
set -euo pipefail

QS_REPO=https://github.com/quickshell-mirror/quickshell; QS_TAG=v0.3.2
NIRI_REPO=https://github.com/YaLTeR/niri;              NIRI_TAG=v26.04
WORK="${XDG_CACHE_HOME:-$HOME/.cache}/aqua/build"

say()  { printf '\033[1;36m  ◉\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m  !\033[0m %s\n' "$*" >&2; }
die()  { warn "$*"; exit 1; }

if command -v apt-get >/dev/null; then PM=apt
elif command -v dnf >/dev/null; then PM=dnf
elif command -v zypper >/dev/null; then PM=zypper
elif command -v pacman >/dev/null; then PM=pacman
else die "Unknown package manager: install the build tools yourself, then run cmake/cargo as in this script."; fi

install_pkgs() {
  case "$PM" in
    apt)    sudo apt-get install -y --no-install-recommends "$@" ;;
    dnf)    sudo dnf install -y "$@" ;;
    zypper) sudo zypper --non-interactive install --no-recommends "$@" ;;
    pacman) sudo pacman -S --needed --noconfirm "$@" ;;
  esac
}

# ── build dependencies ────────────────────────────────────────────────────
qs_deps() {
  case "$PM" in
    apt) echo build-essential cmake ninja-build pkg-config git spirv-tools \
              qt6-base-dev qt6-base-private-dev qt6-declarative-dev qt6-declarative-private-dev \
              qt6-wayland-dev qt6-wayland-private-dev qt6-shadertools-dev qt6-svg-dev \
              libcli11-dev libjemalloc-dev libwayland-dev wayland-protocols libdrm-dev libgbm-dev libegl-dev \
              libvulkan-dev libpipewire-0.3-dev libpam0g-dev libpolkit-agent-1-dev libglib2.0-dev ;;
    dnf) echo gcc-c++ cmake ninja-build pkgconf-pkg-config git spirv-tools \
              qt6-qtbase-devel qt6-qtbase-private-devel qt6-qtdeclarative-devel \
              qt6-qtwayland-devel qt6-qtshadertools-devel qt6-qtsvg-devel \
              cli11-devel jemalloc-devel wayland-devel wayland-protocols-devel libdrm-devel mesa-libgbm-devel mesa-libEGL-devel \
              vulkan-headers pipewire-devel pam-devel polkit-devel glib2-devel ;;
    zypper) echo gcc-c++ cmake ninja pkgconf git spirv-tools \
              qt6-base-devel qt6-base-private-devel qt6-declarative-devel qt6-declarative-private-devel \
              qt6-wayland-devel qt6-wayland-private-devel qt6-shadertools-devel qt6-svg-devel \
              cli11-devel jemalloc-devel wayland-devel wayland-protocols-devel libdrm-devel libgbm-devel Mesa-libEGL-devel \
              vulkan-headers pipewire-devel pam-devel polkit-devel glib2-devel ;;
    pacman) echo base-devel cmake ninja git spirv-tools qt6-base qt6-declarative qt6-wayland qt6-shadertools qt6-svg \
              cli11 jemalloc wayland wayland-protocols libdrm mesa vulkan-headers libpipewire pam polkit glib2 ;;
  esac
}
niri_deps() {
  case "$PM" in
    apt) echo build-essential clang pkg-config git cargo rustc libudev-dev libgbm-dev libxkbcommon-dev \
              libegl-dev libwayland-dev libinput-dev libdbus-1-dev libsystemd-dev libseat-dev \
              libpipewire-0.3-dev libpango1.0-dev libdisplay-info-dev ;;
    dnf) echo gcc clang pkgconf-pkg-config git cargo rust systemd-devel mesa-libgbm-devel libxkbcommon-devel \
              mesa-libEGL-devel wayland-devel libinput-devel dbus-devel libseat-devel \
              pipewire-devel pango-devel libdisplay-info-devel ;;
    zypper) echo gcc clang pkgconf git cargo rust systemd-devel libgbm-devel libxkbcommon-devel \
              Mesa-libEGL-devel wayland-devel libinput-devel dbus-1-devel libseat-devel \
              pipewire-devel pango-devel libdisplay-info-devel ;;
    pacman) echo base-devel clang git rust libxkbcommon mesa wayland libinput dbus seatd pipewire pango libdisplay-info ;;
  esac
}

fetch() {  # fetch <repo> <tag> <dir>
  if [ -d "$3/.git" ]; then git -C "$3" fetch -q --depth 1 origin tag "$2"; git -C "$3" checkout -q "$2"
  else git clone -q --depth 1 --branch "$2" "$1" "$3"; fi
}

build_quickshell() {
  say "Quickshell $QS_TAG: build tools"
  # shellcheck disable=SC2046
  install_pkgs $(qs_deps)
  fetch "$QS_REPO" "$QS_TAG" "$WORK/quickshell"
  say "Quickshell $QS_TAG: building (a few minutes)"
  # Not needed by AQUA, and each needs more libraries: crash reporter
  # (breakpad), X11, i3/Sway and Hyprland integrations.
  cmake -S "$WORK/quickshell" -B "$WORK/quickshell/build" -GNinja -DCMAKE_BUILD_TYPE=RelWithDebInfo \
    -DCMAKE_INSTALL_PREFIX=/usr/local -DDISTRIBUTOR="AQUA (built from source)" \
    -DCRASH_HANDLER=OFF -DX11=OFF -DI3=OFF -DHYPRLAND=OFF >/dev/null
  cmake --build "$WORK/quickshell/build"
  sudo cmake --install "$WORK/quickshell/build" >/dev/null
  cp "$WORK/quickshell/build/install_manifest.txt" "$WORK/quickshell.files"
  say "Quickshell: $(/usr/local/bin/qs --version 2>/dev/null | head -1)"
}

build_niri() {
  say "niri $NIRI_TAG: build tools"
  # shellcheck disable=SC2046
  install_pkgs $(niri_deps)
  fetch "$NIRI_REPO" "$NIRI_TAG" "$WORK/niri"
  say "niri $NIRI_TAG: building (ten minutes or so)"
  ( cd "$WORK/niri" && cargo build --release --locked )
  local n="$WORK/niri" files=()
  sudo install -Dm755 "$n/target/release/niri" /usr/local/bin/niri
  sudo install -Dm755 "$n/resources/niri-session" /usr/local/bin/niri-session
  sudo install -Dm644 "$n/resources/niri.desktop" /usr/local/share/wayland-sessions/niri.desktop
  sudo install -Dm644 "$n/resources/niri-portals.conf" /usr/local/share/xdg-desktop-portal/niri-portals.conf
  sudo install -Dm644 "$n/resources/niri.service" /usr/local/lib/systemd/user/niri.service
  sudo install -Dm644 "$n/resources/niri-shutdown.target" /usr/local/lib/systemd/user/niri-shutdown.target
  files=(/usr/local/bin/niri /usr/local/bin/niri-session /usr/local/share/wayland-sessions/niri.desktop
         /usr/local/share/xdg-desktop-portal/niri-portals.conf /usr/local/lib/systemd/user/niri.service
         /usr/local/lib/systemd/user/niri-shutdown.target)
  printf '%s\n' "${files[@]}" > "$WORK/niri.files"
  # login managers read /usr/share/wayland-sessions only
  [ -e /usr/share/wayland-sessions/niri.desktop ] || {
    sudo mkdir -p /usr/share/wayland-sessions
    sudo ln -s /usr/local/share/wayland-sessions/niri.desktop /usr/share/wayland-sessions/niri.desktop
    echo /usr/share/wayland-sessions/niri.desktop >> "$WORK/niri.files"
  }
  say "niri: $(/usr/local/bin/niri --version 2>/dev/null)"
}

uninstall() {
  for f in "$WORK"/quickshell.files "$WORK"/niri.files; do
    [ -f "$f" ] || continue
    say "Removing what $(basename "$f" .files) installed"
    while read -r p; do [ -n "$p" ] && sudo rm -f -- "$p"; done < "$f"
    rm -f "$f"
  done
}

[ $# -gt 0 ] || { sed -n 2,13p "$0"; exit 0; }
mkdir -p "$WORK"
for a in "$@"; do
  case "$a" in
    quickshell) build_quickshell ;;
    niri) build_niri ;;
    --uninstall) uninstall ;;
    -h|--help) sed -n 2,13p "$0" ;;
    *) die "Unknown: $a (quickshell, niri or --uninstall)" ;;
  esac
done
