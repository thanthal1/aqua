#!/bin/bash
# Make AQUA's lock screen the login screen too (greetd).
#
#   sudo quickshell/scripts/aqua-greeter-install.sh [USER]   set it up, or update it
#   sudo quickshell/scripts/aqua-greeter-install.sh --remove put the old login back
#
# What it does:
#   - copies AQUA's shell to /usr/local/share/aqua/quickshell (root-owned:
#     the greeter only runs code you can't change without sudo). Run it again
#     after updating AQUA to update the login screen.
#   - makes /var/lib/aqua-greeter/home, where your shell keeps a copy of your
#     look (aqua-greeter-sync.sh). Yours to write, the greeter's to read,
#     nobody else's.
#   - installs /usr/local/bin/aqua-greeter and /etc/aqua-greeter/niri.kdl
#     (with your keyboard layout and touchpad settings)
#   - keeps the current login screen as /etc/aqua-greeter/fallback: it runs
#     whenever AQUA's can't start
#   - points greetd at aqua-greeter (the old file: config.toml.pre-aqua)
#   - if gnome-keyring is installed and greetd's PAM file doesn't have it yet
#     (Arch's doesn't, Debian's and Fedora's do): logging in unlocks your saved
#     app logins. Both lines are optional, so they can't keep you out.
# greetd isn't restarted: the new login screen shows from the next login.
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "Run it with sudo." >&2; exit 1; }
QS="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"
AQUA="$(dirname "$QS")"
GREETD=/etc/greetd/config.toml
CONF=/etc/aqua-greeter
LIB=/var/lib/aqua-greeter
PAM=/etc/pam.d/greetd
PAM_NOTE="# AQUA: unlock saved app logins (gnome-keyring) with the login password"

if [ "${1:-}" = "--remove" ]; then
  if [ -f "$GREETD.pre-aqua" ]; then cp -f "$GREETD.pre-aqua" "$GREETD"; echo "greetd: back to the previous login screen"; fi
  rm -rf /usr/local/share/aqua/quickshell /usr/local/bin/aqua-greeter "$CONF" "$LIB"
  # only the lines this script added
  if grep -qxF "$PAM_NOTE" "$PAM" 2>/dev/null; then
    sed -i "/^# AQUA: unlock saved app logins/,+2{/^# AQUA: unlock\|pam_gnome_keyring/d}" "$PAM"
  fi
  echo "AQUA's login screen is removed (from the next login)."
  exit 0
fi

user="${1:-${SUDO_USER:-}}"
[ -n "$user" ] && [ "$user" != root ] || { echo "Say whose login it is: sudo $0 USER" >&2; exit 1; }
uhome="$(getent passwd "$user" | cut -d: -f6)"
for c in greetd niri qs rsync; do command -v "$c" >/dev/null || { echo "$c isn't installed" >&2; exit 1; }; done
[ -f "$GREETD" ] || { echo "$GREETD is missing: is greetd the login manager?" >&2; exit 1; }
# whom greetd runs the login screen as: `greeter` on Arch and openSUSE, `greetd`
# on Fedora, `_greetd` on Debian. Its config says, under [default_session]: the
# user of an [initial_session] is whoever is logged in by themself.
greeter=""
for u in "$(sed -nE '/^[[:space:]]*\[default_session\]/,/^[[:space:]]*\[[^d]/s/^[[:space:]]*user[[:space:]]*=[[:space:]]*"([^"]+)".*/\1/p' "$GREETD" | tail -1)" greeter greetd _greetd; do
  if [ -n "$u" ] && [ "$u" != root ] && getent passwd "$u" >/dev/null; then greeter="$u"; break; fi
done
[ -n "$greeter" ] || { echo "There's no user for the login screen (is greetd installed?)" >&2; exit 1; }
ggroup="$(id -gn "$greeter")"

# 1. the code, root-owned
install -d -m 755 /usr/local/share/aqua
rsync -a --delete --chown=root:root --chmod=Du=rwx,Dgo=rx,Fu=rw,Fgo=r "$QS/" /usr/local/share/aqua/quickshell/
chmod 755 /usr/local/share/aqua/quickshell/scripts/*.sh /usr/local/share/aqua/quickshell/scripts/*.py 2>/dev/null || true
echo "1/5  AQUA's shell copied to /usr/local/share/aqua/quickshell"

# 2. the snapshot folder: the user writes, the greeter reads
install -d -o "$user" -g "$ggroup" -m 2750 "$LIB" "$LIB/home"
# and the greeter's own: the desktop picked last time on the login screen
install -d -o "$greeter" -g "$ggroup" -m 700 "$LIB/state"
echo "2/5  $LIB/home: $user writes, $greeter reads; $LIB/state: the greeter's"

# 3. the launcher and its niri, with the user's own input settings
install -d -m 755 "$CONF"
install -m 755 "$QS/scripts/aqua-greeter" /usr/local/bin/aqua-greeter
python3 - "$AQUA/niri/greeter.kdl" "$uhome/.config/niri/config.kdl" "$CONF/niri.kdl" <<'PY'
import re, sys
tpl, user_cfg, out = sys.argv[1:4]
t = open(tpl).read()
def block(s, name):
    # the first top-level `name { … }`, braces matched (strings and comments are rare in input blocks)
    m = re.search(r'(?m)^' + name + r'\s*\{', s)
    if not m: return None
    i, depth = m.end(), 1
    while i < len(s) and depth:
        if s[i] == '{': depth += 1
        elif s[i] == '}': depth -= 1
        i += 1
    return s[m.start():i] if depth == 0 else None
try:
    mine = block(open(user_cfg).read(), "input")
except OSError:
    mine = None
if mine:
    t = t.replace(block(t, "input"), mine)
# and what you chose in Settings › Mouse & keyboard
try:
    chosen = block(open(user_cfg.replace("config.kdl", "aqua-options.kdl")).read(), "input")
except OSError:
    chosen = None
open(out.replace("niri.kdl", "options.kdl"), "w").write((chosen or "// nothing chosen in Settings") + "\n")
t = t.rstrip("\n") + '\n\ninclude "./options.kdl"\n'
open(out, "w").write(t)
print("     keyboard and touchpad: " + ("yours, from config.kdl" if mine else "the defaults"))
PY
if ! niri validate -c "$CONF/niri.kdl" >/dev/null 2>&1; then
  cp "$AQUA/niri/greeter.kdl" "$CONF/niri.kdl"
  echo "     (your input block didn't validate on its own: using the defaults)"
fi
echo "3/5  /usr/local/bin/aqua-greeter and $CONF/niri.kdl"

# 4. the current login screen becomes the fallback
current="$(sed -n 's/^command *= *"\(.*\)"$/\1/p' "$GREETD" | head -1)"
if [ -n "$current" ] && [ "$current" != /usr/local/bin/aqua-greeter ]; then
  printf '#!/bin/sh\n# The login screen from before AQUA'"'"'s: runs when AQUA'"'"'s can'"'"'t start.\nexec %s\n' "$current" > "$CONF/fallback"
  chmod 755 "$CONF/fallback"
  [ -f "$GREETD.pre-aqua" ] || cp "$GREETD" "$GREETD.pre-aqua"
fi
[ -x "$CONF/fallback" ] || printf '#!/bin/sh\nexec tuigreet --time --remember --cmd niri-session\n' > "$CONF/fallback"
chmod 755 "$CONF/fallback"
echo "4/5  fallback: $(sed -n 's/^exec //p' "$CONF/fallback" | cut -c1-70)…"

# 5. greetd
python3 - "$GREETD" <<'PY'
import re, sys
p = sys.argv[1]; s = open(p).read()
s2 = re.sub(r'(?m)^(command\s*=\s*)".*"$', r'\1"/usr/local/bin/aqua-greeter"', s, count=1)
if s2 == s and 'aqua-greeter' not in s:
    sys.exit("couldn't find greetd's command line")
open(p, "w").write(s2)
PY
echo "5/5  greetd runs AQUA's login screen from the next login (old file: $GREETD.pre-aqua)"

# saved app logins open with the login password
if command -v gnome-keyring-daemon >/dev/null && [ -f "$PAM" ] && ! grep -q pam_gnome_keyring "$PAM"; then
  printf '%s\n' "$PAM_NOTE" "-auth      optional     pam_gnome_keyring.so" "-session   optional     pam_gnome_keyring.so auto_start" >> "$PAM"
  echo "     logging in unlocks your saved app logins (gnome-keyring)"
fi

# the first snapshot, as the user
sudo -u "$user" HOME="$uhome" USER="$user" "$QS/scripts/aqua-greeter-sync.sh" || true
uid="$(id -u "$user")"
sudo -u "$user" XDG_RUNTIME_DIR="/run/user/$uid" qs -c aqua ipc call lock syncGreeter >/dev/null 2>&1 || true
