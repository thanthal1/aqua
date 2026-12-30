# Project AQUA

A maximalist **Frutiger Aero** desktop shell: glass, water, sky, leaves and
light, built on **niri** with a hand-written **Quickshell** shell.
It aims to look like the optimistic tech future of 2007, with the features of a
2026 desktop. It is not a Windows XP or Vista skin.

This file is the design log: what was built, why, how the parts fit together,
and what is still unverified.

---

## Contents

1. [Install](#install)
2. [Design rules](#design-rules)
3. [The pieces](#the-pieces)
4. [Keybinds](#keybinds)
5. [Settings](#settings)
6. [How it was built: the log](#how-it-was-built-the-log)
7. [Status: verified vs. not](#status-verified-vs-not)
8. [Credits and licences](#credits-and-licences)

---

## Install

**Requirements:** a Linux with [niri](https://github.com/YaLTeR/niri) 26.04 or
newer, and [Quickshell](https://quickshell.org) 0.3 (upstream, or CachyOS's
`noctalia-qs` fork). `./install.sh --packages` sets both up, plus everything
else, on these:

| Distro | Packages from | Built from source | Status |
|---|---|---|---|
| Arch, CachyOS, EndeavourOS, Manjaro | pacman, Arch's repos | nothing | the one AQUA is made on |
| Fedora 43 and newer | dnf; Quickshell from the [COPR](https://copr.fedorainfracloud.org/coprs/errornointernet/quickshell/) | nothing | names checked on Fedora 42 |
| Fedora 42 | dnf (niri 26.04 is packaged) | Quickshell | installed and built in a clean Fedora 42 |
| Ubuntu 26.04, Debian 13 | apt (Ubuntu needs `universe`) | Quickshell and niri | Ubuntu 26.04: installed, built, and AQUA ran in its niri; Debian 13: names checked |
| openSUSE Tumbleweed | zypper | Quickshell if it isn't packaged | names not checked |

On the others the build (`scripts/aqua-build.sh`, pinned to Quickshell
v0.3.2 and niri v26.04, installed to `/usr/local`) takes 10–20 minutes. Run
it again after your distro updates Qt: Quickshell uses Qt's private APIs.
`scripts/aqua-build.sh --uninstall` removes it. Fonts a distro doesn't have
(Nunito, JetBrainsMono Nerd Font) go into `~/.local/share/fonts/aqua`.
Debian keeps the laptop-speaker firmware (`firmware-sof-signed`) in
`non-free-firmware`; enable that if you have no sound. Anything else
(Gentoo, Void, NixOS…): install what `PKGS` in `install.sh` lists, then
run `./install.sh` without `--packages`.

```bash
git clone https://github.com/thanthal1/aqua.git ~/aqua
cd ~/aqua && git checkout "$(git tag -l 'v*' --sort=-v:refname | head -1)"
./install.sh --packages --start
```

The second line puts you on the newest release instead of `main`, which
is where AQUA is developed and can be broken on any given day.

- `--packages` installs the dependencies (needs sudo), with the distro's
  own package manager, and builds what it lacks (above). They include the
  sound firmware and `bluez`, because many laptops have no sound or
  Bluetooth without them. It also enables `bluetooth.service`. If pacman
  fails, the installer stops there and changes nothing else; on the others
  it names the packages it couldn't get and carries on.
- `--start` swaps the running shell for AQUA inside an existing niri session.
- `--greeter` also makes AQUA's lock screen the login screen (greetd).
- Without flags it only places configs, which is safe to re-run.

Every file it would replace is moved to `~/.local/state/aqua/backup/<time>/` first.
Configs are symlinked to the clone, so whatever the clone holds is what runs.

A first install gets two bundled wallpapers (`wallpapers/bundled/`, credits
in its `CREDITS.md`). Add your own photos as
`~/.local/share/aqua/wallpapers/src/<name>.jpg` and re-run `install.sh`, or
pick a folder in Settings › Appearance; see [Wallpapers](#wallpapers).

**Updating.** Settings › About shows the version and updates it; it also looks
once a day and sends a notification when a release is out. It never updates
by itself unless you turn on **Update by itself** there: then it installs a
new version once you've left the computer alone for 3 minutes. The shell
never restarts under a locked screen; it waits until you unlock. From a terminal:

```bash
~/aqua/quickshell/scripts/aqua-update.sh
```

An update moves the clone to the newest release tag, re-runs `install.sh`
and restarts the shell. If `install.sh` fails, it goes back to the version you
had. `--rollback` undoes the last update, `--check` only looks, and
`--channel main` follows every commit instead of releases. A clone with
changes of its own is never touched. The login screen keeps its own copy: run
`./install.sh --greeter` again after an update to bring it along.

**Uninstalling.**

```bash
~/aqua/uninstall.sh --dry-run    # see what it would do
~/aqua/uninstall.sh
```

It removes every link into the clone, puts back the files `install.sh`
backed up, takes AQUA's include out of your niri config (or restores
`config.kdl.pre-aqua`), lets mako handle notifications again and resets the
GTK interface settings. Your AQUA settings and wallpapers stay unless you add
`--purge`. The login screen comes off with
`sudo ~/aqua/quickshell/scripts/aqua-greeter-install.sh --remove`.
Packages stay installed.

**Stuck at the lock screen?** niri keeps a session locked even if the shell
crashes (that's the point of a lock), but lets another locker take over.
Switch to a TTY (Ctrl+Alt+F3), log in and run
`~/aqua/quickshell/scripts/aqua-unlock-rescue.sh`, then switch back and type
your password into swaylock. Three wrong passwords in a row lock the account
for 10 minutes (Arch's `pam_faillock`, as with any locker). Settings ›
Display & lock › Test your password checks it without locking anything.

**The login screen** (`--greeter`) can start any desktop, not only niri:
a pill under the password field lists every desktop installed (the same
session files GDM and SDDM read, `/usr/share/wayland-sessions` and, with
`startx`, `/usr/share/xsessions`), and it remembers the last one picked.
So AQUA's login screen can stay while you try GNOME, Plasma or Hyprland.

**No live reload.** Quickshell normally reloads the shell whenever its files
change. AQUA turns that off: a reload while the screen is locked crashes the
shell (it asks niri for a second lock surface per screen, and niri drops it),
which leaves the session locked with nothing to unlock it. Updates restart
the shell instead. `AQUA_DEV=1` (in the environment the shell starts with)
turns live reload back on for working on AQUA.

AQUA also ships as a profile for [Manifest OS](https://github.com/thanthal1/manifest-os)
(`examples/aqua.json` there), which installs everything from scratch.

What goes where:

| From the repo | To |
|---|---|
| `quickshell/` | `~/.config/quickshell/aqua` (symlink) |
| `niri/aqua.kdl` | `~/.config/niri/aqua.kdl`, `include`d from `config.kdl` |
| `sounds/wav/` (generated) | `~/.local/share/aqua/sounds` |
| `core/cursors/` → built | `~/.local/share/icons/Aqua` |
| `apps/*` | kitty, foot, cava, fuzzel, swaylock, GTK 3/4, qt6ct, Kvantum, Firefox |
| `core/settings.default.json` | `~/.config/aqua/settings.json` (first run only) |

---

## Design rules

These are the user's brief, made concrete.

**Palette.** Every colour derives from these eight:

| Aqua | Ocean | Mint | Lime | Ice | Glass | Teal | Sky |
|---|---|---|---|---|---|---|---|
| `#00BFEA` | `#007ACD` | `#79D9B0` | `#B9ED73` | `#E6FAFF` | `#FFFFFF` | `#147F91` | `#A4B9F4` |

The shell adds a few derived shades in `core/Theme.qml`:

- `abyss #04263F` and `deep #0A3D62` for dark glass and text;
- `sunGold` and `coral` for warmth, warnings and errors.

**Glass is a recipe, not a blur.** Each panel is built by `components/GlassPanel.qml`, which layers:

1. a real compositor blur behind it (niri `background-effect`, requested per region by the shell);
2. a vertical ice-to-ocean gradient body at the user's transparency setting;
3. an aqua glow pooling at the bottom edge, like light through water;
4. a hard-edged gloss highlight across the top half, the signature Aero reflection;
5. a 1px white inner rim and a soft drop shadow.

**Everything round is an orb.** `components/GlossOrb.qml` is the sphere used for every button, avatar,
workspace and toggle. It has a radial body, a specular cap, a halo, and spring
scaling on hover and press.

**Motion is water, not marbles.** Things inflate with `OutBack` or
`OutElastic`, drift on long sine loops, and settle. Nothing spins for no reason.
Every duration goes through `Theme.ms()`, so the *Motion* setting scales or
disables all of it at once. Reduced *Effects* pause the ambient loops
(swimming, sheens, bobbing, bubbles: anything gated on `Theme.ambient`) and
drop the wallpaper's light to 8 frames a second; transitions and hovers still
play. It's in Settings › General › Effects (Reduced, Standard, Full) and is a
tile in the control center, for gaming, say: unlike the computer's own power
mode, it doesn't slow the computer down. In Power saver, AQUA reduces its
effects by itself (Settings › General › Reduce effects in Power saver). Behind windows that
cover most of the screen, Full keeps everything moving, Standard keeps the
wallpaper moving (slower) while bubbles, gadgets and pets rest, and Reduced
holds it all still. A full-screen window rests it all at any level.

**One beat.** Any change in any layer makes niri draw the whole screen again,
so what moves by itself moves together: thirty times a second, on one shared
clock (`core/Beat.qml`), which stops when nothing needs it. If you add
something that loops for ever, use `Loop` (a phase from 0 to 1) or `OnBeat` (a
step), not an endless `NumberAnimation`: while one of those runs, its window
redraws at the screen's full rate. Hovers, windows opening and anything else
that ends use ordinary animations, at full speed.

**Nature + tech.** Bubbles, leaves, fish and sky sit beside live data:
spectrum bars, a speed gauge and a sun-lit globe.

**Usable first.** Dark-glass text is white with a soft shadow, and light-glass
text is deep navy. Hit targets are at least 28px. Keyboard navigation works in
the launcher, and real Wayland protocols are used throughout (layer-shell,
session-lock, notifications, MPRIS, PipeWire).

---

## The pieces

The shell lives in `quickshell/`, entry point `shell.qml`.

### Core singletons (`core/`)

| File | Role |
|---|---|
| `Theme` | Design tokens read from the active style: palette, accent, glass material, radii (`Theme.r()`), fonts, the motion scale, particles and sound voice. |
| `Style` | Loads style packs, lists them, switches style (see [Styles](#styles)). |
| `Config` | `~/.config/aqua/settings.json` via `FileView` + `JsonAdapter`. Live-reloads in both directions. |
| `Sound` | `pw-play` wrapper with volume and debounce. Silent when sounds are off. |
| `Ui` | Which popups are open, DnD, gadgets visible. |
| `Session` | Lock, log out, suspend, reboot, power off. |
| `Beat`, `OnBeat`, `Loop` | The shared clock for everything that moves by itself, and the two ways to join it. |
| `Pointer` | Cursor position over the desktop, so pets and the cat can follow it. |

### Styles

One choice changes the whole look. AQUA ships nine styles, all from the
2004–2013 "Frutiger" family:

| Style | Look | Particles | Sounds |
|---|---|---|---|
| Frutiger Aqua | water and gel glass (the original look) | bubbles | original |
| Frutiger Aero | green hills, blue sky, glossy glass | bubbles | original |
| Aero | frosted window glass, a soft sheen, smaller corners | light motes | original |
| Dark Aero | black glass, a neon edge | light motes | `deep` |
| Frutiger Eco | leaves and clean energy behind green glass | falling leaves | original |
| Frutiger Evil | the same glossy future, on fire | rising embers | `ember` |
| Frutiger Zen | pale stone, sage, still water; dark text on light glass | falling petals | `soft` |
| Frutiger Metro | flat black, square tiles, Zune lime | none | `click` |
| DORFic | white, hard edges, orange | drifting facets | `beep` |

- **Choosing.** Settings › Appearance › Style, or
  `qs -c aqua ipc call aqua style <id>` (`styles` lists the ids).
- **What a style sets.** Palette, glass (tint, gloss, glow, rim, gradient),
  corner roundness, fonts, motion speed, the wallpaper's particles, the sound
  voice, the window palette for the Aqua look, and the accent. Each style
  remembers the accent and window palette you chose while in it.
- **Wallpaper.** A style only changes the wallpaper if you turn on
  *Change the wallpaper with the style*. Then each style brings its own sets,
  and "Rotate" cycles through those. With it off, style sets are hidden from
  the picker and from rotation.
- **Packs.** `quickshell/styles/<id>.json`; your own go in
  `~/.config/aqua/styles/<id>.json` and win over a shipped one with the same
  id. A pack only lists what it changes; the rest comes from the defaults in
  `core/Style.qml`, which are Frutiger Aqua. `tests/styles/check.py` checks
  packs (`python3 -I tests/styles/check.py my-pack.json`).
- **Style wallpapers.** `wallpapers/styles.sh [folder] [style ...]` grades
  `<folder>/<style>/wall.*` and `second.*` (default folder
  `~/Pictures/aqua-styles`) into the sets `<style>-wall` and `<style>-second`,
  in the colours of the pack's `grade`. The photos aren't in git; each set's
  `meta.json` records where its photo came from.
- **Sound voices** are made by `sounds/generate.py` from the original sounds:
  `deep` (lower, darker), `ember` (detuned, driven), `soft` (rounder, more
  room), `click` (just the attack), `beep` (stepped, coarse). A name missing
  from a voice falls back to the original.

### Services (`services/`)

| File | Role |
|---|---|
| Weather | `wttr.in` JSON every 20 min. The location is an IP guess unless set. |
| Daylight | Sun position and phase: dawn, day, golden, dusk, night. |
| Wallpapers | Collection scan and `meta.json` (waterline, spouts, glints). |
| Audio, Brightness, Net, Media, Sys | PipeWire, brightnessctl, nmcli plus `/proc/net/dev`, MPRIS, CPU/RAM/temperature. |
| Notifs | AQUA's own notification server, with history. |
| Apps | Desktop entries, fuzzy search, launch counts. |
| AppIcons | App icon lookup. |
| Stats, Aquarium, Garden | Persistent toy state in `~/.local/state/aqua/`. |
| GadgetStore | The desktop's gadget instances, the built-in catalogue, the custom-gadget spec, JSON import/export and the trust rule. |
| NightLight | Runs `wlsunset`: sunset to sunrise (the weather's times for your place), set times, or always; warmth in kelvin. |
| BatteryAlerts | A notification once a running-down battery reaches `batteryWarn`%, and an urgent one at 5%. Plugging in resets them. |
| Clipboard | The launcher's `;` history: the last 50 texts copied, in memory only. Skips what password managers mark secret. |
| Polkit | AQUA's polkit agent. Requests for administrator rights come to a glass password sheet (`control/AuthDialog.qml`). |
| UserInfo | Display name from passwd, and the profile picture (`~/.face`). |
| Screens | Which screen is the main one, and what each screen gets (bar, dock, wallpaper), from `screenPrefs`. Popups open on the screen you clicked, else the focused one. |
| Outputs | niri's outputs (`niri msg --json outputs`) and the Displays settings: resolution, scale, rotation, position beside the main screen, off. Writes `~/.config/niri/aqua-outputs.kdl`, checked with `niri validate` (the old file comes back if it fails). Screens your `config.kdl` already sets are skipped, since niri doesn't merge `output` sections. |
| NiriOptions | niri's own options in Settings › Windows and Mouse & keyboard (see [niri's options](#niris-options)). |
| LockKeys | Caps and Num Lock, from the keyboard LEDs in `/sys/class/leds`. |
| WallColours | "Colours from the wallpaper": the strongest colour of the main screen's wallpaper (`scripts/aqua-wallcolours.py`, ImageMagick), pulled into Aero range. Theme turns the style's blues to it; the Aqua look's default palette follows. |

### Wallpapers

`wallpaper/Wallpaper.qml` is a live wallpaper built on a real photo.

- **Grading.** `wallpapers/process.sh` crops and upscales the photo, then
  grades five variants with ImageMagick:
  - *day*: vibrance, cyan soft-light, bloom, vignette;
  - *dawn*, *golden* and *dusk*: multiply-gradient sky washes plus a horizon glow;
  - *night*: darkened, navy multiply, stars masked into the sky, highlight glow.
- **Rotation.** The wallpaper cross-fades between variants as the real sun
  moves. Mod+W previews the phases, and Mod+Shift+W changes collection.
- **Choosing one.** Settings › Appearance › Wallpaper shows them as
  thumbnails: pick one, rotate them all, or **Add an image…** (any
  jpg/png/webp). An added image is usable in a second or two: it's fitted to
  the screen and put in all five time-of-day slots. `process.sh` then grades
  the real dawn, golden, dusk and night versions in the background (a minute
  or two; the thumbnail says "making dawn & night…") and they replace the
  copies. The original is kept in `wallpapers/src/`. The × on a thumbnail
  sends it to the trash. AQUA's own (`globe-ocean`, made from a photo you
  supply) is the default.
- **A wallpaper folder.** Settings › Appearance › Wallpaper folder points
  at any folder; its images (up to 200) join the thumbnails and Rotate all,
  and new files show up when you open Settings, or within 30 seconds while
  it's open. Settings shows two rows and a
  *Show all* card; thumbnails are small copies made once in the background
  (`~/.cache/aqua/wallpaper-thumbs`). They're used as they are, with
  no time-of-day versions, since grading a whole folder would take hours.
- **Fit and framing.** Settings › Appearance › Fit, framing and water lays out
  the wallpaper showing now, and each wallpaper keeps its own layout:
  - *Fill* (the default) covers the screen. Drag the picture in the preview
    to choose what stays in view, and scroll or use the slider to zoom.
  - *Fit* shows the whole picture (a panorama stays a panorama) on a blurred
    copy of itself.
  - *Stretch* squeezes it to the screen's shape.
  - *Center* shows it at its own size, also on a blurred copy of itself.
  - *Tile* repeats it at its own size.

  The preview is the screen shrunk, drawn by the same component as the
  desktop (`components/WallpaperImage.qml`), so it matches exactly. The lock
  and login screens use the layout too.
- **Water.** A picture has no water until somebody says so. AQUA's own
  wallpapers do, with the `waterline` in the set's `meta.json` (0–1 down the
  picture, 0 = all underwater, -1 = none). For any other, or to change
  theirs, use the controls below that preview: *Water line* and drag it to
  the surface, the *Water level* slider, *All underwater* or *No water*. The
  fish, the jellyfish, the light and the bubbles keep to it, and it moves
  with the picture. *Reset water* goes back to what the wallpaper says.
- **Time of day off.** *Change with the time of day* off keeps the daytime
  version all day.
- **GIFs and videos.** A GIF, an animated WebP or a video (mp4, webm, mkv,
  mov) can be the wallpaper, from **Add an image…** or the wallpaper folder.
  It plays silently on a loop, with the particles on top, and the fit and
  framing options apply (Tile fills for a video).
  - It pauses while the screen is locked and with Reduced effects, and only the wallpaper
    showing plays during a cross-fade.
  - Added to the collection, it keeps its file as `motion.<ext>` (named in
    `meta.json`) beside still frames, and isn't graded: there are no
    time-of-day versions.
  - The lock and login screens show a still frame: the set's own, or for a
    folder file one made with the thumbnails (ffmpeg for videos).
  - Settings marks them on their thumbnails.
- **Light.** One additive shader (`wallpaper/shaders/light.frag`) draws
  caustics below the waterline, god rays, surface glitter and a slow sheen. It
  is capped so it never washes the photo out.
- **Particles.**
  - Bubbles rise from below the waterline and pop at the surface.
  - They move in step with the light, so they add no redraws
    (`wallpaper/Drift.qml`). With Standard effects they go in small groups.
    Only rain, snow and the bubbles from your cursor use a particle system.
  - Droplets spray from the photo's own splash points (`meta.json` spouts).
  - Sparkles glint on its highlights.
  - Fireflies come out at night.
- **Weather reaction.** Rain, snow and lightning particles follow the live
  weather, and cloud cover dims the god rays.
- **Interaction.** Moving the cursor leaves a bubble trail. Clicking bursts
  bubbles with a "bloop" and counts toward the bubble counter. Middle-click
  cycles the phase.

### Top bar (`bar/`)

A floating glass capsule by default. **Settings › Bar & dock** changes it:

- **Type:** floating (a pill, the orb overhanging it); attached (end to end
  along the edge); or framed (it carries on round the screen as a thin glass
  frame, `bar/BarFrame.qml`, and windows sit inside it).
- **Curved corners** (attached and framed): the glass curves where it meets
  the screen, like the concave corners of a phone's status bar; framed, they
  round the frame's inner opening.
- Top or bottom (the panels it opens follow it), roundness for the pill,
  three heights, the big orb on or off, and auto-hide (it slides off and
  comes back when the pointer touches that edge, or while something it
  opened is open; not when framed).
- **Widgets:** three sections, left, centre and right, each filled from a
  catalogue of 22 (`bar/BarWidgets.js`, drawn by `bar/BarWidget.qml`):
  workspaces, window title, taskbar, clock and weather, now playing, tray,
  recording, Wi-Fi, Bluetooth, volume, microphone, brightness, battery,
  night light, keep awake, power profile, CPU and memory, notifications,
  screenshot, a launcher button, power and control centre. Arrows reorder
  them and move them between sections. A widget with nothing to show (no
  battery, nothing playing) hides itself.

The default layout, from left to right:

- a big overhanging **aqua orb** with a conical ring that spins while you point at the bar: left-click for
  the launcher, right-click for the control center;
- **workspace spheres** (the focused one widens and glows; scroll to switch);
- the focused window's title;
- a centre **clock capsule** with the date and weather (click for the calendar);
- a now-playing pill with a live spectrum, tray icons, and glossy status orbs
  for network, volume and notifications;
- a liquid battery capsule and the control-center orb;
- a cup while **Keep awake** is on (click it to stop).

### Launcher (`launcher/`)

A full-screen sheet that inflates out of the orb. It includes:

- a time-of-day greeting with the weather;
- a search capsule with an aqua focus glow;
- pinned and most-used app orbs;
- a 6-column app grid with reflections;
- power orbs.

Search prefixes:

| Prefix | Does |
|---|---|
| none | apps (fuzzy) |
| a sum (`2+2*7`) | calculator; Enter copies the result |
| `?` | web search |
| `>` | AQUA commands (lock, restart, next wallpaper…) |
| `:` | emoji, by name (`:heart`); Enter copies it |
| `;` | clipboard history; Enter copies it again, Delete forgets it |

Open windows whose title or app matches come first in ordinary searches,
with a small badge; Enter switches to them. The emoji list
(`launcher/Emoji.js`) is every single-codepoint emoji Noto Color Emoji
draws, named from Unicode; `scripts/make-emoji.py` rebuilds it.

Keys: arrows, Tab, Enter and Esc. `qs -c aqua ipc call aqua emoji` and
`… clipboard` open it in those modes (bindable in Settings › Shortcuts).

### Dock (`dock/`)

A floating glass shelf with pinned and running apps. Icons magnify under the
cursor, are reflected in the shelf, show a glowing bead when running, and
bounce on launch.

- Left-click focuses the app, or cycles through its windows.
- Middle-click opens a new window.
- Right-click pins or unpins.
- **Hide the dock** (Settings › Bar & dock) sinks it below the screen; the
  bottom edge brings it back. **Show the dock** off removes it entirely:
  niri doesn't need one, with the launcher and the bar's Taskbar widget.

The dock's surface is 184px tall, but only the bottom 120px take input; the
rest is headroom so a magnified, bouncing icon's name bubble isn't cut off.
The running bead sits on the shelf, just above its front lip.

### Notifications (`notifications/`)

Bubbles that inflate in at the top right with a countdown line and action
buttons. They pop when clicked or when they time out. The robot pet announces
them too.

### Control center (`control/`)

A right-side glass panel with:

- user (your profile picture; click it for Settings), uptime, battery, edit
  (the pencil), settings, lock, and power (the power menu);
- toggles for Wi-Fi, Bluetooth, Do not disturb, Sounds, Power mode, Gadgets,
  Effects (each click is the next level), Night light (hold it for its
  settings), Keep awake, Screenshot and Record screen. Wi-Fi and Bluetooth have a **›** that opens a picker (long-press
  works too; `qs -c aqua ipc call aqua wifi` / `bluetooth` open them):
  - **Wi-Fi:** nearby networks, the one you're on highlighted, saved ones
    marked. A new secured network opens a password field in its row. The
    password goes to NetworkManager through stdin, never a command line
    (which any user can read). Trying a network drops the current one
    first, so a failed join falls back to your saved network;
  - **Bluetooth:** paired and nearby devices, pairing prompts included;
- volume and brightness sliders, a microphone mute button, and, while apps
  are playing sound, a mixer button that opens a slider and mute per app;
- a media card with album-art reflection and a spectrum;
- notification history.

**Yours to arrange.** The pencil (or Settings › Bar & dock › Arrange the
control center) turns on editing: drag things to move them, **−** removes, the
corner button changes the size (a quarter, half or all of the width), and the
shelf below adds what isn't there, including a microphone, next-wallpaper and
clipboard tile. Save keeps it, Cancel or Escape doesn't, and *Reset to AQUA's
own* starts over. It's saved as `controlItems`. `ControlItems.js` lists what
there is, `ControlItem.qml` draws it and `EditCover.qml` is the editing layer,
which only exists while you edit. Things you remove aren't made at all.

Appearance and per-window settings used to be here too. They live in
Settings now (Appearance, Windows), which kept this panel short. The panel
is as tall as its contents; when they don't fit, it scrolls, with the
scrollbar in its own lane and the contents fading out at the rounded
edges instead of being cut off square.

Window rules (Settings › Windows) are written as niri window-rules to
`~/.config/niri/aqua-rules.kdl`, which `aqua.kdl` includes, and niri
applies them live. Writes are debounced, so dragging a slider doesn't
thrash niri. Each new rules file goes to `aqua-rules.kdl.new`, is checked
with `niri validate`, and only replaces the real one if niri accepts it.
niri rejects its *whole* config over one bad line, and then the next
login has no AQUA: no shell, no keybinds, and niri's stock autostarts
(waybar) instead. That happened once, because an opacity of `1` was
written without a decimal point, which niri won't take.

**Calendar popup.** A month grid where today is a pulsing orb, a 3-day
forecast, and world clocks.

**Power menu** (`control/SessionMenu.qml`). Five big orbs: lock, sleep, log
out, restart, shut down; keys 1–5 pick. Restart, shut down and log out count
down first (`sessionCountdown` seconds, 10 by default, 0 for straight away)
with Cancel (Esc) and Now (Enter), so a stray click can be taken back.
`qs -c aqua ipc call aqua power` opens it.

**Administrator password** (`control/AuthDialog.qml`). When an app asks
polkit for rights (pkexec, a settings panel), a glass sheet says what it
wants and as whom, and asks for the password; a wrong one shakes it.

### Settings (`settings/`)

A real settings window: floating glass, opened with Mod+I, the gear in the
control center, or `qs -c aqua ipc call aqua settings <page>`. Its structure
is **ported from noctalia-shell's settings panel** (MIT; see Credits):

- a sidebar of pages, with Ctrl+Tab / Ctrl+Shift+Tab to move between them;
- **search** over every setting (`settings/Pages.js` is the index). Picking
  a result opens its page, scrolls to the row and makes it glow. Ctrl+F
  focuses search; `ipc call aqua settingsFind "<words>"` does the same from
  a script;
- sub-tabs inside a page;
- Esc clears the search, then closes the window.

| Page | What's on it |
|---|---|
| General | 24-hour clock, units, weather location, effects (Reduced, Standard, Full), reduced effects in Power saver |
| Appearance | accent colour, glass clarity, animation, wallpaper (rotate or pick one, interval, weather-reactive), time-of-day preview |
| Windows | **Look:** focused/unfocused opacity, corners, frost; frames (on/off, width, colour), shadows, apps' own title bars; **Aqua look** (every app, palette, strength). **Layout & movement:** space between windows, how wide new ones open, centring, tabs, workspaces, the overview and its corners, window animations and their speed. **Per app:** Aqua look and its palette, opacity, glass, float, border, dim (same as the control center) |
| Mouse & keyboard | **Mouse:** focus follows the mouse, pointer to the focused window, middle-button paste, speed, acceleration, scrolling, left-handed, when the pointer hides. **Touchpad:** the same and tapping, dragging, right-clicking, when to ignore it. **Keyboard:** layouts and how to switch them, the Caps Lock key, Num Lock, key repeat |
| Connections | **Wi-Fi:** on/off, nearby networks, join with a password, disconnect, forget saved networks. **Bluetooth:** on/off, visible to others, connected / paired / nearby devices, pair, connect, auto-connect per device, forget; options for auto-reconnect and hiding unnamed devices |
| Sound | output and input device pickers, volume and mic volume with mute, desktop sounds on/off and volume (with a test button) |
| Shortcuts | every keyboard shortcut, AQUA's and niri's: search, change, add, open the file |
| Display & lock | brightness, lock-after minutes, lock now |
| Desktop | gadgets (show, Gadget Studio, tidy), pets (each one on/off), world clocks |
| Bar & dock | **Bar:** type, position, height, the orb, hiding it, its widgets. **Control center:** arrange it. **Dock:** show or hide it; pinned apps: reorder, remove, search installed apps to pin |
| About | version and updates, release notes, files, the design log, credits |

The kit it's built from: `SettingsSection`, `SettingRow` (label,
description, control; `key` for search), `AquaSwitch`, `ValueSlider`,
`Choice`, `SubTabs`, `Swatches`, `DeviceChoice`.

### niri's options

(`services/NiriOptions.qml`, `scripts/aqua-niri.py`)

What niri can do is usually set by editing `config.kdl`. The options people
look for are in Settings › Windows and Mouse & keyboard instead:

- **Only what you choose is written**, to `~/.config/niri/aqua-options.kdl`,
  which `aqua.kdl` includes last. Everything else stays, and shows in
  Settings, as your niri config has it. *Put these back* undoes a page.
- **Your config.kdl can still win.** An option you set after the
  `include "./aqua.kdl"` line overrides AQUA's. Its row in Settings is grey
  and says which file has it.
- **Some sections are written whole.** niri merges most sections between
  files, but replaces `mouse`, `touchpad`, `xkb` and `hot-corners`. AQUA
  starts from yours, so a `scroll-button` you set by hand stays. With no
  `xkb` in your config, it starts from the system's layouts (`localectl`).
- **Two need your file changed.** Nothing in a later file can switch off
  `focus-follows-mouse` or `warp-mouse-to-focus`. Switching one off puts
  `/-` in front of its line in `config.kdl` (niri's way to comment out one
  option); switching it on again takes that away. The file as it was before
  the first time is kept as `config.kdl.pre-options`.
- Every change goes through `niri validate` in a scratch folder first.

The login screen uses the keyboard, mouse and touchpad choices after
`./install.sh --greeter`.

Left to `config.kdl`: trackpoints, trackballs, tablets and touchscreens, the
power button, the Mod key, the pointer's size, blur, and scrolling
while you drag at the screen's edge. `tests/niri/check.py` tries every option against
the installed niri; run it after a niri update.

### Bluetooth (`services/BluetoothService.qml`)

**Ported from noctalia-shell's BluetoothService** (MIT). It covers adapter
power and discoverability, scanning (only while a device list is open),
connected/paired/nearby lists (named devices first), battery levels, and
auto-connect remembered per device in `~/.local/state/aqua/bluetooth.json`.

Pairing goes through `quickshell/scripts/bluetooth-pair.py`, noctalia's
helper that drives `bluetoothctl` so BlueZ has a pairing agent. It then
trusts the device and retries the connection. **Changed from noctalia:**
the original answers "yes" to passkey prompts automatically. AQUA's
version reports every prompt to the shell and waits for you: **confirm a
6-digit code**, **type a PIN**, or **type a code on a keyboard**. The prompt
appears in Settings and in the control center's device list (the › on
the Bluetooth tile).

### The Aqua look (`services/WindowRules.qml`)

An opt-in restyle for any app, modelled on **Dark Reader**: Dark Reader
restyles websites you switch it on for; the Aqua look restyles apps. It is
**off by default**. Switch it on for every app, or one app at a time:

- **Mod+Shift+A** toggles it for the app you're in. The OSD bubble fills
  ("Aqua on") or drains ("Aqua off");
- the **Aqua** button on an app's row in Settings → Windows or the
  control center;
- `qs -c aqua ipc call aqua aquaLook <app-id>` (empty = the focused app);
  `aquaPalette <app-id> <palette>` also picks its palette; `aquaStrength
  <app-id> <0-100>` sets its own strength; `resetApp
  <app-id>` forgets all of an app's rules; `launch <desktop-id>` starts an
  app the way the launcher does.

What an app gets, all as niri window rules:

| Layer | How |
|---|---|
| Frame | a 4px gradient border in the palette (sky → leaf by default) |
| Rim | a thin white edge outside the colour, bright at the top and fading down, like the edge of a sheet of glass (niri's focus ring) |
| Tint | the same gradient painted *behind* the window (`draw-border-with-background`), showing through as the window goes see-through |
| Frost | blur behind the window, with boosted saturation and a little grain |
| Glow | a shadow in the palette's colour instead of grey |

- **Palettes:** Sky, Lagoon, Leaf, Aurora, Pearl, Ember, Graphite and Amber.
  There's a default, and each app can pick its own.
- **Strength**, with a default and an optional value per app, decides how
  far the look goes, in three stages:

  | Stage | Strength | Frame | Inside the app |
  |---|---|---|---|
  | **Tint** | 0–30% | thin glow, nearly opaque | accents only: selection, links, switches, sliders. Web pages get a light palette wash |
  | **Restyle** | 40–60% | stronger glow, more glass | the full bright Frutiger palette with dark text. Web pages get a sky-to-leaf background, recoloured headings, glossy capsule buttons and rounded glass inputs |
  | **Full Aqua** | 70–100% | deepest tint, 60–72% opacity | everything, plus AQUA's rounded font (Nunito) and embossed labels. Web pages turn into a Frutiger fan site: every surface goes clear over the gradient, all text is dark and in Nunito (icon fonts and code excepted), panels and cards get Aero glass (a white top band fading into the palette, 20px corners, a double drop shadow), page headers and nav bars become light glossy capsules with a coloured rim, menus are frosted. Only page landmarks (`header`, `nav`, ARIA roles) and whole class words (`card`, `panel`, `navbar`…) count, and only the outermost bar or card is decorated, so apps with generated class names (Discord's `header_k2` message lines, `panels_d4` user area) aren't turned into capsules in capsules.

  **Site fixes** (Restyle and up), the way Dark Reader does it: some web apps
  draw everything from their own theme colours, including gradients and
  `::before` strips no generic rule can reach. For those, AQUA overrides the
  theme colours themselves with light Aqua values, and the blanket "every
  surface clear" rule skips them so their hover and selected states survive.
  So far: **Discord** (its ~70 colour names read from its public stylesheet;
  sidebars become frosted glass columns, the channel bar an Aero command bar,
  the message box a glossy capsule). Add more in `SITE_FIXES` in
  `scripts/aqua-look.py`. From 90%, if you turn on **Wallpaper behind web pages** (Settings › Windows; off by default), your wallpaper sits behind pages (never behind apps with a site fix, like Discord), text gets a soft white halo so it reads on the picture, and the page title turns to outlined chrome; at 100% top bars float gently (unless the system asks for reduced motion) |
- **"Every app" mode** is one rule with an `exclude` for each app you
  switched off, plus AQUA's own windows.
- **Opacity:** an app's own opacity setting still wins over the Aqua
  look's.

**Inside the app** (`quickshell/scripts/aqua-look.py`). niri can't shade
a window's own pixels, and AQUA is a shell, not a niri fork. So, like Dark
Reader, the inside is recoloured through each app's own theming, and only
for apps whose look is on. The script reads the same settings, regenerates
whenever they change, and writes only files that differ.

| Apps | How | When it shows |
|---|---|---|
| GTK 4 / libadwaita (Nautilus, Mission Center…) | AQUA's `gtk.css` reads every colour as `var(--aqua-look-NAME, default)`; themes `~/.local/share/themes/AquaLook-<palette>-<level>` define them (Full Aqua also sets the font). The launcher and dock start the app with `GTK_THEME=AquaLook-<palette>-<level>`, and from Restyle up with libadwaita's light scheme | next launch from AQUA |
| Qt (Dolphin, Strawberry…) | Kvantum themes `AquaLook-<palette>-<level>` (AquaGlass recoloured; at Tint only its selection and link colours) and an `[Applications]` list in `kvantum.kvconfig`. In "every app" mode the default becomes the active theme and switched-off apps go back to AquaGlass. Kvantum can't set fonts | next launch, from anywhere |
| Firefox | `chrome/userContent.css` → `~/.local/share/aqua/look/userContent.css`, one of the three web stages above. It's a user stylesheet, so its `!important` rules beat a page's own | Firefox restart |
| kitty | `~/.config/kitty/aqua-look.conf`, included last by AQUA's `kitty.conf`; kitty is told to reload. Tint: cursor, selection, links, borders, tabs; Restyle up: background and text too | immediately |
| foot | `~/.config/foot/aqua-look.ini`, included last by AQUA's `foot.ini` | new windows |

- Only the (palette, level) pairs in use are generated, and unused ones
  are removed.
- **One base palette.** Every palette is AQUA's sky colours rotated to a
  new hue. Only the aqua and blue colours move, fading out at the edges
  of that range, so a lime cursor, green "success" or red warning keeps
  its meaning.
- **Not covered:** GTK 3 apps (GTK 3 has no CSS variables, and the only
  one installed here is the network connection editor), and apps that
  draw their own interface (Electron apps such as Claude, games).
- **Already running:** a GTK app that's already running, or that started
  outside AQUA's launcher or dock, keeps its colours until it's started
  from AQUA.

**Rules survive restarts.** Every per-app rule (Aqua look, opacity, glass,
floating, borders) is saved by app-id in `~/.config/aqua/settings.json`
and written to `~/.config/niri/aqua-rules.kdl`. niri applies it to every
window that app opens, so closing and reopening an app, or rebooting,
keeps it.

### Capture bar: screenshots and recording (`recorder/`, `services/Recorder.qml`)

Screenshots and screen recording share one bar:

```
 [ Screenshot | Record ]  ·  Area  Screen  Window  ·  (Sound)  ·  Cancel  [ Capture area ]
```

- **Open it** on Screenshot with Print, Mod+Shift+S or the **Screenshot**
  tile in the control center. Open it on Record with Mod+Shift+R, Ctrl+Print
  or the **Record screen** tile. **Tab** switches sides. A glossy bead slides
  across: aqua for Screenshot, red for Record.
- **Aim:**
  - **Area:** drag anywhere, from any aim. The real pixel size shows under
    the area.
  - **Screen:** the screen glows at its edge. Click it, or press the button.
  - **Window** (screenshots only): a row of the windows on this screen, by
    icon and title. Click one. niri draws the window by itself, even if
    something covers it.
  - Keys: A, S and W pick the aim, Enter takes it, Esc cancels.
- **Screenshots** freeze the screen while you choose (a still from `grim`,
  about 70 ms), so menus and tooltips stay put. The shot comes from that
  still. When you press:
  - a shutter sounds, a white flash goes off, and the picture floats off
    to the corner;
  - it's saved to `~/Pictures/Screenshots` and copied to the clipboard;
  - a bubble with the picture offers Open / Show in Files.
- **Recording:** choose the sound (None / What's playing / Microphone) and
  press **Record**. A glossy **3-2-1 bubble** counts in over what's being
  recorded, and the bar is gone before the first frame.
  - While recording, the top bar shows a **red light and the time**. Click it,
    or press the Record key again, to stop. Screenshots still work meanwhile.
  - It saves to `~/Videos/Recordings` as H.264 + AAC `.mp4`. A **"Recording
    saved"** bubble with a thumbnail offers Open / Show in Files.
- **Without the bar:** Mod+Print shoots the focused window straight away.

`scripts/aqua-shot.sh` takes the screenshots (`freeze`, `area`, `screen`,
`window`). It works from a terminal too, and crops the still with
ImageMagick.

`scripts/aqua-record.sh` does the recording and works from a terminal too
(`start`, `stop`, `status`):

- Video comes from `wf-recorder`, through niri's screen-copy protocol.
- It uses hardware H.264 when the GPU really can (it encodes one test frame
  per boot to find out), and `libx264` on the CPU otherwise.
- Sound is a separate `pw-record` stream joined to the video when you stop.
  "What's playing" listens to the default output's monitor, so it never
  switches a Bluetooth headset into its call-quality mode. Recording a
  headset's own microphone does.

IPC:
- **The bar:** `capture` (open on Screenshot, or close), `record` (open on
  Record, or stop a recording), `captureMode shot|record`,
  `captureAim area|screen|window`, `captureGo` (= Enter).
- **Straight away:** `screenshotScreen`, `screenshotWindow`, `recordScreen`.
- **Recording:** `recordStop`, `recordState`.

### OSD (`osd/`)

Volume and brightness show as a glass bubble that fills with liquid. The
Aqua look shortcut uses the same bubble, full or drained, and so do a
keyboard layout switch and Caps Lock going on or off.

### Saved logins

niri has nowhere for apps to save logins, so `install.sh --packages`
installs gnome-keyring. Your login password unlocks it: Debian's and
Fedora's greetd are set up for that, and on Arch `--greeter` adds the two
lines to `/etc/pam.d/greetd`. GDM, SDDM and LightDM do it themselves. With
automatic login there's no password to unlock it with, so it asks.

Browsers use the keyring as they are. Electron apps pick by the desktop's
name, don't know niri, and then save nothing. So the launcher and dock start
them with `--password-store=gnome-libsecret` (`scripts/aqua-electron.py`
finds them). From a terminal, a keybind or autostart, add that yourself.

### More than one screen

Each screen gets its own bar, dock and wallpaper, set in Settings ›
Bar & dock, Appearance (the "All screens / <screen>" choice above the wallpapers) and
Display & lock. The main screen has the pets and new gadgets go to the
screen you're on; a gadget's right-click menu moves it to the next screen.
Display & lock also sets each screen's resolution, scale, rotation and where
it sits beside the main one (see Outputs above).

### Welcome and What's new (`welcome/`)

A new install opens a short setup: style, bar, dock and a few extras
(`setupDone` in settings; an install from before it counts as done).
After an update, AQUA shows the `CHANGELOG.md` notes for the releases you
hadn't seen (`lastSeenVersion`). Settings › About shows them again.

### Lock screen (`lock/`)

A real `ext-session-lock-v1` lock checked by PAM, not an overlay.

- **Background:** the live wallpaper, blurred, with rising bubbles.
- **Clock:** a huge translucent glowing clock, the date and the weather.
- **Avatar:** an orb inside an auth ring, with your profile picture in it if
  you've set one. The ring breathes while waiting,
  pulses lime while checking, and turns coral and shakes on a wrong password.
- **Password:** bubble dots in a frosted capsule.
- **Extras:** now-playing and battery.

Ways to lock:

- Mod+Escape;
- after `lockAfterMinutes` idle;
- `qs -c aqua ipc call lock lock`.

Beside the lock timer, `screenOffMinutes` turns the screens off (niri's
`power-off-monitors`) and `suspendMinutes` sleeps. All three respect idle
inhibitors: Keep awake holds one, and so does a playing video.

`qs -c aqua ipc call lock preview` shows the same face in a harmless overlay
(Esc closes it). It exists to check the look without locking.
Mod+Shift+Escape runs a themed `swaylock` as an independent fallback.

### Login screen (`greeter.qml`)

The lock screen is the login screen too. greetd shows the same face (same
clock, weather, wallpaper and bubbles) with Restart and Shut down at bottom
left, and logs you in through greetd instead of unlocking.

```
greetd → /usr/local/bin/aqua-greeter → niri -c /etc/aqua-greeter/niri.kdl → qs -p greeter.qml
```

- **Set it up** with `./install.sh --greeter` (sudo). It does it all
  (`scripts/aqua-greeter-install.sh`) and backs up greetd's file as
  `config.toml.pre-aqua`. greetd isn't restarted: it shows from the next login.
  Run it again after updating AQUA. `--remove` puts the old login back.
- **Its own niri:** a tiny one with your keyboard and touchpad settings and
  no keybinds, so there's no way out to a terminal.
- **It can't read your home:** greetd runs it as the `greeter` user, and your
  home is private. So:
  - the code is a root-owned copy in `/usr/local/share/aqua/quickshell`, and
  - your shell keeps a copy of your look in `/var/lib/aqua-greeter/home`
    (`scripts/aqua-greeter-sync.sh`): settings, sounds, the wallpaper that's
    showing (shrunk; it's blurred anyway) and how it's laid out, and who
    logs in. Only you can write it, and only you and the greeter can read
    it. It updates when the wallpaper or settings change.
  - it shows your name, from your account, not its own user's.
- **Never locked out:** if AQUA's login screen can't start (niri or
  quickshell missing, a broken file, no snapshot yet), the previous login
  screen runs instead (`/etc/aqua-greeter/fallback`, the old tuigreet line).
- **With Manifest OS:** a manifest's `login.greeter_command` keeps it, so
  applying the manifest doesn't put tuigreet back:
  `"login": { "greeter_command": "/usr/local/bin/aqua-greeter" }`.

### Gadgets (`widgets/`)

Gadgets live on the desktop layer, under windows. Twenty-two are built
in, and you can make your own. Drag a gadget to move it; its position is
saved. Mod+G hides them all.

**Managing them.** What's on the desktop is a list of *instances* in
`~/.config/aqua/desktop-gadgets.json`, each with a type, a position and,
for custom gadgets, a spec. Add as many as you like, including the same
built-in twice. A new install starts with none: add them in the Gadget
Studio (Mod+Shift+G).

- **Hover a gadget:** a × in its corner removes it, as in Vista's sidebar;
  custom gadgets also get a wrench that opens them in the Studio.
- **Right-click a gadget:** Edit (custom ones), Duplicate, Export as JSON,
  Add gadgets…, Remove.
- **In the Studio's editor:** Remove from desktop.
- **Right-click the desktop, or press Mod+Shift+G:** opens the **Gadget
  Studio**, a floating glass window with three tabs:
  - **Add gadgets:** every built-in as a live preview (click to add); your
    library (every `.json` in `~/.config/aqua/gadgets/`); New custom
    gadget; Paste JSON from clipboard.
  - **On your desktop:** every gadget with Edit, Duplicate, Export and
    Remove, plus *Tidy built-ins to their default spots*.
  - **Editor:** build a custom gadget with a live preview.

**Custom gadgets** (`widgets/CustomGadget.qml`) are made from the same kit
as the built-ins:

| Part | Options |
|---|---|
| Body | Pod, Capsule, Pebble, Slab, Monitor or Dome; any colour; small, medium or large |
| Screen lines (up to 6) | **Text**; **Command output** (re-run every *n* seconds); **Meter** (a command that prints 0–100); **Graph** (a command that prints any number, plotted over time). Each line can have a label; text lines can be big. |
| Keys (up to 4) | A glossy key with an icon and a tooltip that runs a shell command, then refreshes the screen |
| Status LED | Lit while a command succeeds, or while its output contains some text; four colours |

Commands run with `sh -c` as you. The editor's preview never runs them:
partly-typed commands could be dangerous, so it shows sample values.
Saving puts the gadget live on the desktop.

**JSON format** (`aqua-gadget`, version 1). Export writes
`~/.config/aqua/gadgets/<name>.json` and copies the JSON to the clipboard:

```json
{
  "format": "aqua-gadget", "version": 1, "type": "custom",
  "name": "Ping",
  "body":   { "kind": "capsule", "color": "#3FE0C5", "size": "s" },
  "lines":  [ { "kind": "command", "text": "PING", "command": "ping -c1 1.1.1.1 | …", "interval": 5 },
              { "kind": "graph",   "text": "MS",   "command": "…", "interval": 5 } ],
  "buttons":[ { "glyph": "󰑐", "label": "Retry", "command": "…" } ],
  "led":    { "command": "ping -c1 -W2 1.1.1.1", "match": "", "color": "#5CFF6A" }
}
```

A built-in exports as just `{"format": "aqua-gadget", "version": 1,
"type": "weather"}`. Unknown fields are dropped and lengths are capped on
import.

**Imported gadgets don't run until you allow them.** A gadget from a file
or the clipboard comes in *untrusted*: the Studio lists every command it
would run, with *Add and allow* or *Add, don't run yet*. On the desktop,
an untrusted gadget shows "NEEDS YOUR OK" until it's allowed in the
editor. Trust is never written into exported files, so sharing a gadget
never carries your approval along with it.

**Examples** in `gadgets/` are copied into your library on install: Now
Playing (playerctl, with transport keys), Disk Space, Ping, and a 25-minute
Focus Timer.

**Scripting** through IPC (`qs -c aqua ipc call aqua <fn>`): `studio`,
`listGadgets` (JSON), `addGadget <type>`, `removeGadget <uid>`,
`exportGadget <uid>`, `editGadget <uid>`, and `importGadget <file>` (added
untrusted; the Studio opens for review).

**They're hardware, not cards.** The first version used rounded glass
rectangles with a title. That was rejected as "ugly and lazy", with a 2006
glossy MP3 player as the reference. Every gadget is now a moulded object
built from one kit in `components/`:

| Part | What it is |
|---|---|
| `AeroBody` | Moulded glossy plastic in an organic silhouette (`pebble`, `pod`, `dome`, `disc`, `capsule`, `tv`, `cell`, `pot`, `rounded`). Lit like an object: drop shadow, body gradient, inner bevel (light top edge, dark bottom), light pooling in the belly, a big specular lens on top, a crisp rim. |
| `AeroLcd` | A recessed screen in a glossy white bezel, optionally cushion-shaped. Content is drawn as "ink" and passed through `shaders/dotmatrix.frag`, which quantises it onto round LCD pixels. Unlit pixels stay faintly visible, with a phosphor glow behind and a curved glare streak on the glass. |
| `LcdText` / `LcdMarquee` | Text in a real **5×7 dot-matrix character set** (`Lcd5x7.js`: the classic HD44780-style ASCII set plus ▶ ‖ ■ ° ↑ ↓ ♪ ☀ ☁ ☂ ❄ ☾ ⌁ and more), drawn exactly on the dot grid, with ×2/×3 sizes for big digits. The marquee scrolls one dot at a time, like a real player. |
| `LcdIcon`, `LcdBars`, `LcdMeter` | Dot-art weather icons, dot bar graphs, segmented meters. |
| `AeroButton` | A glossy white pill/disc key sunk into a socket. It presses in. |
| `AeroLed` | A tiny glowing status LED. |

| Gadget | The object |
|---|---|
| Music | **AquaPod**: a pebble player modelled on the reference. Cushion LCD with play state, big time, live dot spectrum and a scrolling track. Transport keys down the left curve, volume on the right, and an LED that glows while playing. Drives any MPRIS player; Play opens Strawberry if none is running. |
| Digital clock | Pod clock radio: triple-size dot digits, blinking colon, seconds meter, heartbeat LED. |
| Analog clock | Desk clock on two feet: white dial under a domed crystal, sprung navy hands, coral second hand. |
| Weather | Domed base station. Its antenna tip glows the colour of the sky. Dot-art icon, temperature, scrolling conditions, 3-day forecast, refresh key. |
| System | Little CRT-shaped monitor: segmented CPU/RAM meters, temperature, uptime, scrolling CPU trace. The LED turns coral when the machine is working hard. |
| Network | Capsule router: two antennas flicker with traffic; SSID, down/up rates, traffic graph. |
| Speed | Round gauge: recessed blue dial, log scale 1 KB/s–100 MB/s, sprung needle, LCD readout. |
| Battery | Translucent battery cell with the charge as glowing liquid, bubbles while charging, LCD label. |
| Calendar | Tear-off pad in a plastic stand with chrome binding rings. |
| World clock | Slim unit, one LCD line per city with a sun or moon. |
| Visualizer | **AquaSound** speaker dock: woofers thump with the bass; dot equaliser in the middle. |
| Quote / Fish facts | Lime and coral pagers that page through a message, with a next key. |
| Moon | Indigo dial with a deep-space window and an LCD strip. |
| Globe | Desk globe (real-sun shader) with a chrome meridian on a stand. |
| Aquarium | Persistent tank with a lit lid and a cabinet base (status LCD and feeder key). Fish have names and traits, get hungry, and breed every 10 meals. |
| Plant | Moulded pot on a saucer with an LCD and a water key. It grows with time at the desk, flowers, wilts and sleeps. |
| Photo | Pearl-white digital frame for `~/Pictures`. |
| Bubble counter | A floating glass bubble over an LCD base that counts every bubble popped. |
| Mascot | Drip the droplet, who dresses for the weather, on a pedestal nameplate. |
| Happiness | Mood orb glowing coral → gold → lime, with an LCD saying why. |
| Lava lamp | Metaball shader in a glass lamp. |

### Pets (`pets/`)

They live in the wallpaper's own layer, under the gadgets and every window, so
they add no layer for niri to draw. The robot is the exception: it announces
notifications, so it pops up on the notification layer. Each pet can be
switched off in Settings › Desktop; right-clicking one opens that page.

| Pet | By itself | With you |
|---|---|---|
| Cat | Stretches, and hunts a butterfly that comes too low. | Runs after the cursor, up onto the dock if need be, and jumps for it. Stroke it and it purrs; click it too often and it sulks. Always lands on its feet. |
| Penguin | Waddles beside the dock and stops to look. | Follows a cursor near the ground, hops when clicked, and slides on its belly when thrown. |
| Fish | Four of them cross the water now and then. | Click in the water to feed them. They stop to look at a cursor that comes near, gather round one that keeps still, and scatter from a very fast one. The blowfish blows itself up when clicked. |
| Jellyfish | Each stroke pushes it up, then it sinks. | Lights up when clicked. Flees if you rush at it. |
| Butterfly | Flutters by now and then. | Keep the cursor still on the desktop and it may land on it. |
| Frog | Pops up from behind the dock and croaks. Ducks when the cat comes along the dock. | Click it and it ducks and comes up somewhere else. Catch it five times in a row. |
| Climber | A gel blob that inches up the screen edge, slips and strolls back. | The bounciest one to throw. |
| Robot | Pops in to read out new notifications (silent in DnD). | |

Everyone but the frog and the butterfly can be picked up and thrown: they
bounce off the walls, land on the dock or the floor, and fish splash back into
the water. While music plays, the penguin, the blob and the frog dance.
With Reduced effects they rest, and wake up for a few seconds when touched.

The swimmers keep to the wallpaper's water (see *Water* under the wallpaper);
with none, or too little to swim in, they stay away.
The animals are from Microsoft's Fluent Emoji (MIT, see `NOTICE`), with the
cat's jump reshaped from its standing frames; the blob is AQUA's own.

#### Drawing a pet (for artists)

The animals above are stand-ins, and better ones are very welcome. You don't
need to write any code: you make the frames, one command turns them into a
pet, and AQUA does the moving.

**The look.** Glossy and rounded, like a gel button or a 2007 water
advert: soft light from the top left, a clear highlight, a little light
coming back from below. They sit on photos, so a rendered or painted animal
fits better than a flat, outlined one. No shadow on the ground, and nothing
but the animal in the picture.

**The frames each one needs.** Frame counts are a guide; 24 frames a second
is the normal speed.

| Pet (file name) | Actions | What to draw | Faces |
|---|---|---|---|
| Cat (`cat`) | `idle`, 48–72 frames | Standing: a tail swish, a stretch, a look around. The first frame is the plain stand it returns to. | left |
| | `leap`, 12–20 | One whole jump, in place: gather, push off, stretched out in the air, front paws reaching down, land. AQUA moves and tilts it. A run is made of these too, until there's a `run`. |
| | `run`, 8–12, *optional, most wanted* | One full stride. Without it, the cat runs by bounding. | |
| | `sleep`, 24–48, *optional, wanted* | Curled up and breathing, on the same ground line. Used after 25 quiet seconds. | |
| Penguin (`penguin`) | `walk`, 24–48 | Two steps, one to each side. It must be upright in the first and the middle frame: it only moves forward while it leans. | you |
| | `idle`, 1–72 | Standing, looking about. | |
| Frog (`frog`) | `idle`, 48–72 | Blinking, looking, throat moving. Only the top shows above the dock, so a head and shoulders is enough. | you |
| Jellyfish (`jellyfish`) | `swim`, 48–72 | One stroke: the tentacles snap shut, then open slowly. `push` in `pets.json` says which part of it moves the animal, from 0 to 1. | you |
| Fish (`tropical_fish`, `fish`, `blowfish`) | `swim`, 24–66 | The tail and fins. Stay in place: AQUA moves it across. | left |
| Butterfly (`butterfly`) | `fly`, 16–72 | Wing beats, seen from above, head up. AQUA tilts it the way it flies. | up |
| Robot (`robot`) | `talk`, 24–52 | Talking and blinking. | you |
| Climber (`blob.svg`) | one square picture | AQUA squashes and stretches it, so the feet belong on the bottom edge. | you |

**The files.**

- PNG with a transparent background, one file per frame, named in order
  (`001.png`, `002.png`…), one folder per action. A GIF, an animated PNG or
  WebP, or a video with transparency works too.
- Every frame, in every action of a pet, on the same size of canvas. 512 × 512
  is good and 256 × 256 is the least. Don't crop them: the command trims all
  frames together, so the animal doesn't jump about between actions.
- Every action is a loop: the last frame leads into the first.
- Feet on the same line in every frame, except in the air.
- For an animal that faces left, don't draw the other side. AQUA mirrors it.

**Try it.** You need ImageMagick, and ffmpeg for animated files:

```bash
cd ~/aqua/quickshell
scripts/pet-sheet.py cat --height 138 --faces left \
    idle=~/cat/idle leap=~/cat/leap run=~/cat/run
```

That writes `assets/pets/cat.png` and its entry in `assets/pets/pets.json`.
Name every action the pet has, as it replaces the whole sheet. An action can
borrow frames from an earlier one, counted from 0: `idle=walk:0-0`. Good
heights are 208 for the jellyfish, 138 for the cat and about 100–126 for the
rest; that's sharp on a high-resolution screen. Then switch the pet on in
Settings › Desktop and restart AQUA:

```bash
qs -c aqua kill; niri msg action spawn -- qs -c aqua -d
```

**Send it in.** Open a pull request, or an issue with the frames attached if
you don't use git. Say how you'd like to be credited and under which licence:
MIT, CC0 or CC BY 4.0 (not a non-commercial one, as AQUA is free for any
use). It has to be your own work. If you can, add the source file (Blender,
Krita, After Effects…), so others can add actions later.

An animal that isn't in the list needs a little code for how it behaves. Open
an issue with a sketch and what it should do.

### Sounds (`sounds/generate.py`)

All sounds are synthesized with numpy, so there are no licensing questions:

| Sound | Plays on |
|---|---|
| glassy notify | notifications |
| bubble / workspace | bubbles, workspace switches |
| swoosh | launcher |
| toggle | switches |
| launch / drop | app launch, dock drops |
| close | any app's window closing: a pop in time with niri's bubble-pop close animation |
| shutter | a screenshot: two soft clicks of filtered noise with a glint of glass between |
| error | wrong password |
| lock / unlock | locking and unlocking |
| startup chime | login (once per session) |

They're built from detuned sine partials with fast attacks, exponential
decays, short pitch glides and a little stereo shimmer: bright, glassy,
watery. Regenerate them with `python3 sounds/generate.py`.

**Typing sounds** (`quickshell/scripts/aqua-keys.py`): a soft bubble pop for
every key you type, in any app, like the iPhone keyboard's clicks but
bubbly. Every pop is made fresh for its keystroke (~0.1 ms), so none
repeat: typing keys follow a wandering pitch (a random walk across about an
octave, pulled back toward the middle) with their own jitter and varied
length, rise and splash, and now and then a tiny or a big bubble. Space is a
bigger rounder bubble, enter two (sometimes three) rising after each other,
and delete one that sinks, a little lower with each repeat. Shortcuts (anything with Ctrl, Alt or Super held) stay silent. It reads
the keyboard devices directly (your account needs the `input` group), and
only ever looks at what *kind* of key was pressed; nothing is recorded,
printed or sent. One PipeWire stream is fed just ahead of real time, so a
pop lands ~20 ms after the key; after two quiet seconds it stops feeding it.
The shell runs it while Settings › Sound › Typing sounds is on, and it exits
with the shell, even after a crash. `aqua-keys.py --demo` types a phrase.

### niri (`niri/aqua.kdl`)

| Area | Setting |
|---|---|
| Blur | Strong compositor blur (3 passes, a touch of noise, boosted saturation) for all glass. |
| Windows | 16px rounded corners; inactive windows go slightly translucent and frosted; terminals and file managers are always glass. |
| Borders | Soft shadows, and a gradient aqua → lime 3px frame on the focused window once you switch it on (Settings › Windows): niri keeps borders off unless an included file says `on`. |
| Open / close | Window open is a custom GLSL **bubble reveal**: a circle grows from a random point with a glossy rim. Window close is a **bubble pop**: the window shrinks into a bubble, its rim flashes, and it bursts. |
| Motion | Spring physics for everything else. |
| Overview | Mod+Tab zooms out over a deep-ocean backdrop, with the wallpaper placed inside it. |

### Cursor (`core/cursors/`)

Hand-drawn SVG glossy aqua cursors (arrow, hand, I-beam, busy), built into an
XCursor theme with `xcursorgen` at 24–96px.

### App theming (`apps/`)

| App | Theme |
|---|---|
| kitty / foot | Dark aqua glass (≈72% opaque, blurred by niri), aqua/mint/lime ANSI palette, beam cursor with a trail. |
| GTK 3/4 + libadwaita | Translucent deep-ocean windows, glossy Aero headerbars, pill glass buttons, liquid switches and sliders, aqua selection. |
| Qt (Dolphin, Strawberry) | Kvantum **AquaGlass**, recoloured from the translucent KvRoughGlass. Papirus icons via qt6ct. |
| Firefox | `userChrome.css` glossy aqua toolbar, glass-pill tabs, capsule URL bar with a glow. |
| Others | Fuzzel, cava and swaylock are themed to match. |

---

## Keybinds

Every shortcut, AQUA's and niri's, lives in one file:
`~/.config/niri/shortcuts.kdl`. It's a plain niri `binds { }` block in
groups (`// ── name ──`), included from `config.kdl`, so it's fine to edit by
hand. **Settings › Shortcuts** shows and edits the same file:

- **Find:** search by keys, name or action.
- **Change:** click a shortcut. Press the new keys (or toggle Super/Ctrl/Alt/Shift:
  niri keeps the Super combos it already uses, so they don't reach the page),
  choose what it does (an AQUA action, a window or workspace action, open an
  app, or run a command), and name it.
- **Clashes:** shown as you type. Saving can take the keys from the other
  shortcut.
- **Options:** group, works on the lock screen, switch off (`/-` in the file),
  remove.
- **Add shortcut** makes a new one. **Reset to AQUA's** puts the defaults
  (`niri/shortcuts.kdl` in this repo) back and keeps the old file.

`scripts/aqua-shortcuts.py` does the file work (`list`, `save`, `reset`):

- The first time, it moves `config.kdl`'s own `binds` block into
  `shortcuts.kdl`, comments and all, and keeps `config.kdl.pre-shortcuts`.
- Every save is checked first: the whole niri config goes through
  `niri validate` in a scratch folder with the new file in place. If niri
  says no, nothing changes and its error shows on the page.
- niri reloads the file as soon as it's saved.
- One caution: a Manifest OS manifest with `keybindings` writes its own
  `config.kdl`, and its binds would then sit there instead.

The defaults:

| Keys | Action |
|---|---|
| Mod+Space / Mod+D | Launcher |
| Mod+A | Control center |
| Mod+G | Show/hide gadgets |
| Mod+Shift+G | Gadget Studio (also: right-click the desktop) |
| Mod+I | Settings |
| Mod+Shift+A | Aqua look on/off for the focused app |
| Mod+N | Do not disturb |
| Print / Mod+Shift+S | Capture bar: screenshot (Tab for recording) |
| Mod+Print | Screenshot the focused window |
| Mod+Shift+R / Ctrl+Print | Capture bar: record (again to stop) |
| Mod+W / Mod+Shift+W | Preview time of day / next wallpaper |
| Mod+Escape | Lock |
| Mod+Shift+Escape | swaylock fallback |
| Mod+Return / Mod+Shift+Return | kitty / foot |
| Mod+E · Mod+B · Mod+Shift+D | Dolphin · Firefox · fuzzel |
| Mod+Q | Close window |
| Mod+1…6, Mod+Shift+1…6 | Workspaces / move to workspace |
| Mod+Tab | Overview |
| Mod+F · M · C · R · V · T | Fullscreen · maximize · centre · width preset · float · tabbed |
| Media, volume and brightness keys | Through the shell (OSD bubble + sounds) |

---

## Settings

`~/.config/aqua/settings.json` edits live. Most settings are also in the
control center.

| Key | Values |
|---|---|
| `accent`, `accentSecondary` | any colour |
| `wallpaper` | `"auto"` or a collection name |
| `wallpaperLayouts` | `{ "<wallpaper>": { "fit": "fill"\|"fit"\|"stretch"\|"center"\|"tile", "x", "y" (0–1), "zoom" (1–4) } }`; missing = fill, centred |
| `wallpaperDaylight` | `false`: always the daytime version |
| `style`, `styleWallpaper` | the style's id; `true` lets a style change the wallpaper |
| `rotateHours` | how often `auto` changes collection |
| `weatherReactive` | rain/snow/lightning on the desktop |
| `animationIntensity` | 0 (still) … 1 (default) … 2 |
| `transparency` | 0 (frosted) … 1 (clear glass) |
| `performance` | the effects: `"max"` (Full), `"balanced"` (Standard) or `"eco"` (Reduced: ambient motion paused, slower wallpaper light) |
| `controlItems` | the control center, in order: `"wifi"`, or `"wifi:s"` with a size (`s` quarter, `m` half, `w` full); `[]` is AQUA's own arrangement, `["none"]` an empty one |
| `terminalReady` | `true`: one kitty waits in the background (`kitty -1 --instance-group aqua`), so terminals open at once |
| `ecoOnPowerSaver` | `true`: the Power saver profile reduces AQUA's effects |
| `sounds`, `soundVolume` | |
| `typingSounds`, `typingVolume` | bubble pops while typing, in any app; volume on top of `soundVolume` |
| `recordAudio`, `recordCountdown`, `recordFolder` | screen recordings: `"off"`, `"system"` or `"mic"`; the 3-2-1; `""` = `~/Videos/Recordings` |
| `use24h`, `units`, `weatherLocation` | `weatherLocation` empty = IP guess |
| `lockAfterMinutes`, `screenOffMinutes`, `suspendMinutes` | idle minutes before locking, screens off, sleep; 0 = never |
| `sessionCountdown` | seconds the power menu counts down before restart, shut down or log out; 0 = at once |
| `batteryWarn` | % at which a running-down battery warns (0 = only the urgent 5% one) |
| `nightLight.*` | `enabled`; `schedule` `"sun"`\|`"times"`\|`"always"`; `temp` (kelvin); `from`, `to` (`"HH:MM"`) |
| `bar.*` | `position` `"top"`\|`"bottom"`; `shape` `"floating"`\|`"full"`\|`"framed"`; `outerCorners`; `frame` (px); `roundness` 0–1; `size` `"compact"`\|`"normal"`\|`"tall"`; `orb`; `autoHide` |
| `barLeft`, `barCenter`, `barRight` | widget ids, in order (`bar/BarWidgets.js`). Top level: lists inside a nested group don't load |
| `dockEnabled`, `dockAutoHide` | `false`: no dock at all; `true`: the dock hides until the pointer reaches the bottom edge |
| `clipboardHistory` | `false`: no `;` history in the launcher |
| `pinned` | dock app ids |
| `windows.*` | `activeOpacity`, `inactiveOpacity`, `cornerRadius`, `blurInactive` |
| `niri` | niri's own options, only the ones you've chosen, e.g. `{ "focusFollows": "off", "gaps": 20 }`; the names are in `scripts/aqua-niri.py` (`PATHS`) |
| `appRules` | `{ "<app-id>": { "opacity", "inactiveOpacity", "blur", "floating", "noBorder" } }` |
| `worldClocks` | `[{ "name", "tz" }]` |
| `pets.*` | per-pet on/off |
| `mainScreen` | the main screen's output name; empty = the first |
| `screenPrefs` | per screen: `{ "<output>": { "bar", "dock", "wallpaper", "output": { "mode", "scale", "transform", "side", "off" } } }` |
| `wallpaperColours`, `wallColours` | colours from the wallpaper on/off, and what they are now (written by AQUA) |
| `setupDone`, `lastSeenVersion` | the first-run setup has run; the release whose notes you've seen |

Shortcuts use `scripts/aqua-do.sh <target> <function> [argument]` instead of
the IPC below. It takes the same words but only writes a line to a pipe the
shell listens on, so it needs about 3 ms where starting `qs` needs 60 or more.
It prints no answer, and falls back to `qs ipc` when nothing is listening.

IPC: `qs -c aqua ipc call aqua <launcher|control|calendar|gadgets|dnd|phase|wallpaper|volume 0.05|brightness 0.05|sound bubble>`,
and for this round's additions `power`, `session reboot|poweroff|logout|lock|suspend`, `keepAwake`,
`nightLight`, `micMute`, `emoji`, `clipboard`, `launcherQuery <text>` and `setFace <file>` (`""` removes it).
Also `screens` (each screen and what it gets, as JSON), `keyboard` (layouts, Caps and Num Lock), `setup` and `whatsnew`.

---

## How it was built: the log

1. **Survey.** The machine had niri 26.04 on Intel Iris Xe (2880×1800 @ 1.75)
   with the Noctalia shell. The runtime is `noctalia-qs`, a Quickshell fork
   with `Quickshell.Niri`, PipeWire spectrum and `BackgroundEffect.blurRegion`.
   That is everything needed for real glass on niri. **Decision:** keep niri,
   since its blur, custom shaders and springs were enough, and replace
   Noctalia with a purpose-built shell instead of theming it.
2. **Foundations.** Packages (fonts, Papirus, Kvantum, qt6-shadertools,
   numpy…) and power-profiles-daemon.
3. **Theme core.** Palette, glass recipe and motion system first, so every
   later piece shares them.
4. **Wallpaper, first attempt.** The first wallpapers were fully procedural
   GLSL scenes (ocean, island, digital grid). Feedback: *use real Frutiger
   Aero art and edit it, don't invent everything.* The procedural worlds were
   deleted. The wallpaper became a real photo, graded per time of day, with
   only light and particles added in code. The rule is now saved as project
   guidance.
5. **Grading pitfalls.** ImageMagick ignores alpha in `soft-light` and
   `screen` composites, which blew the image out. This was fixed with a
   composite-then-dissolve `blend()` helper. The warm variants still weren't
   warm, so they became multiply-gradient sky washes. A caustic overflow
   turned the water white, so the light is now clamped and capped.
6. **Shell.** Bar, workspaces, launcher, dock, notifications, control center,
   calendar, OSD, lock: each was checked in screenshots and fixed. Fixes along
   the way:
   - the window title overlapped the clock;
   - a GlossOrb child's `parent` was resolving to the inner face;
   - the OSD liquid rendered square until it got a circular mask;
   - the analog-clock rotation had a binding loop.
7. **Scale bug.** Gadgets rendered about 1.5× too big. A leftover
   `QT_SCALE_FACTOR=1.5` in the session environment was multiplying on top
   of niri's own 1.75 scale. The shell now pins
   `QT_SCALE_FACTOR=1` for itself (`//@ pragma Env`), and the compositor
   scale alone decides.
8. **Gadgets, pets, sounds, cursor, app themes, installer, Manifest profile, docs.**
9. **Second review, and fixes:**
   - **Pets went in front of windows.** They moved to the desktop layer;
     the robot moved to the notification layer.
   - **The cursor was still the default.** The shell had been started from a
     terminal with `XCURSOR_THEME=default`, so the desktop, bar and gadgets
     asked for Adwaita. The shell now pins `XCURSOR_THEME=Aqua`, and niri
     launches it.
   - **Apps were scaled twice.** Manifest's display-scaling drop-in
     (`/etc/profile.d/zz-manifest-scale.sh`) exports `QT_SCALE_FACTOR=1.5`
     and `GDK_SCALE`, but niri already scales outputs natively. AQUA's niri
     `environment {}` resets them to 1, and the Manifest profile sets
     `display.native_scaling: true` so the drop-in isn't installed.
   - **Window rules** became a setting (see the control center).
   - **Gadgets** were redesigned as hardware (see above). The dot-matrix
     text first used an anti-aliased font, which garbled letters on the dot
     grid; a true 5×7 character set fixed it. Saved gadget positions were
     reset for the new sizes; the old ones are in
     `~/.local/state/aqua/gadgets.json.pre-hardware`.
9. **Gadgets became a collection.** Built-ins were fixed slots before; now
   any gadget can be added more than once, removed, built from scratch in
   the Gadget Studio, and exported or imported as JSON. Custom gadgets run
   shell commands, so the format carries no trust: anything imported runs
   nothing until its commands are allowed.
10. **Sound and Bluetooth didn't work at all.** Both were missing system
    packages, not AQUA bugs:
    - No sound: the laptop's Intel audio DSP needs `sof-firmware`. Without
      it the driver fails to probe (`sof_probe_work failed err: -2`) and
      PipeWire only has a "Dummy Output". The fix was installing
      `sof-firmware` and re-binding the audio device.
    - No Bluetooth: `bluez` wasn't installed (the radio and its firmware
      were fine), and the radio was soft-blocked. The fix was installing
      `bluez bluez-utils`, enabling `bluetooth.service` and running
      `rfkill unblock bluetooth`.
    - The Manifest profile and `install.sh --packages` now include these,
      and the profile enables `bluetooth.service`.
11. **A real Settings window, ported from noctalia-shell.** Noctalia is a
    Quickshell shell built the same way, so its settings panel and its
    Bluetooth service were ported (MIT), restyled in glass and rewired to
    AQUA's settings. Its pairing flow was made safer (see Bluetooth).
12. **Lock screen testing.** The lock was tested through a preview overlay that
   reuses the exact lock face. Engaging a real session lock from an automated
   session risks a lockout with no way to type the password.
13. **The boot that lost the shell.** After a reboot, niri logged "expected
   string scalar, found integer" at `aqua-rules.kdl` (`opacity 1`), threw
   away its whole config and started bare: no AQUA, mako and waybar instead.
   Fix: numbers are always written with a decimal point, and every rules file
   is validated before it replaces the old one (see Control center).
14. **Wi-Fi.** The same day, the Intel AX211's firmware crashed
   (`Microcode SW error`, `NMI_INTERRUPT_LMAC_FATAL`, then `Failed to start RT
   ucode: -110`) and the card stopped answering until a reboot. That's the
   driver and firmware, not AQUA. `/etc/modprobe.d/aqua-iwlwifi.conf` turns
   off Wi-Fi power saving, the usual mitigation, from the next boot; delete
   it to undo.
15. **The clock.** The bar showed UTC: the system time zone was never set
   and network time was off. Time sync was turned on (`timedatectl set-ntp
   true`) and the zone set to America/Boise. The shell reads the zone at
   start, so it needed a restart.
16. **Two Wi-Fi icons.** The second was `nm-applet`'s tray icon (it
   autostarts from `/etc/xdg/autostart`), whose click does nothing under
   niri. The bar hides it; nm-applet keeps running, because it's what asks
   for enterprise-network passwords.
17. **An X that didn't close.** Settings and the Gadget Studio attached
   their X's handler as `mouseArea.onClicked`, through an alias, and it
   never fired. They use the orb's own `clicked` signal now.
18. **Test pages.** `tests/aqua-look/` holds a plain page and a mock built
   from Discord's real class and colour names; `render.sh PALETTE LEVEL`
   renders them through the generated stylesheet in a headless Firefox
   (`WALL=1` for the wallpaper option). They live in the repo because the
   scratch copies kept being wiped by reboots.
19. **A crash on a screenshot notification.** Taking a screenshot made niri
   send "Screenshot captured", and the shell segfaulted building the popup.
   The cause underneath: Qt was upgraded from 6.11 to 6.12 while
   noctalia-qs is still built against 6.11 (it warns at every start), and
   quickshell uses Qt's private QML internals, so converting values between
   C++ and JavaScript can crash. Each notification was kept as a JavaScript
   object holding the live Notification, its action objects and a Date,
   and that object was the popups' and history's Repeater model, so every
   row went through that conversion. Now the model holds plain data (text,
   numbers, `{id, text}` actions, a timestamp) and the live objects sit in
   a separate table that nothing displays; rows are matched by key. A
   rebuild of noctalia-qs against the current Qt is the real fix.
   While the shell was down, D-Bus started mako as a stand-in notification
   server, and mako kept the name after AQUA came back, so AQUA wasn't
   getting notifications. A user-level D-Bus file now makes mako
   non-startable (`~/.local/share/dbus-1/services/fr.emersion.mako.service`;
   `install.sh` adds it).
20. **Adding a wallpaper, take two.** Three complaints: the file picker only
   appeared after Settings closed, adding showed "Preparing…" for 90 seconds
   with no reason given, and there was no way to use a folder of your own.
   The picker is zenity, which hands off to the desktop portal's chooser;
   niri opened that tiled, underneath the floating Settings window. AQUA's
   dialogs are now titled "AQUA · …" and a niri rule floats and focuses
   them. The 90 seconds were `process.sh` grading the five time-of-day
   versions before the image could be used at all; now a plain fitted copy
   goes in first and the grading happens behind it. The thumbnail and
   wallpaper reload when it lands (a revision number on the image URL, since
   the file names don't change). The folder option lists a folder's images
   next to the collection.
21. **A big wallpaper folder, and slow apps.** With a 54-image folder
   (several 4000×3000), Settings decoded every full photo for its cards,
   uncached, and the 30-second rescan replaced the list even when nothing
   changed, rebuilding every card. Now: 320×200 thumbnails made once at low
   priority, lists replaced only when they differ, two rows until *Show
   all*. Files taking ~3 s to open led somewhere else. GTK 4 apps were
   spending ~2.5 s of CPU starting up; on Balanced that's 0.8 s, so the
   cause was Power saver holding the CPU near 750 MHz, with AQUA's ambient
   animation (180%) taking 1.2 cores of it and niri half a core more to
   composite. The fix is the real Eco above, on by itself in Power saver:
   the shell drops from ~120% to ~38% CPU there. Also, Mesa's Intel Vulkan
   driver (`vulkan-intel`) wasn't installed, so GTK drew on the software
   renderer (llvmpipe). That's a system concern, not AQUA's: manifest-os
   installs the software Vulkan driver as a fallback but never added the
   GPU's own, so it was fixed there (per-GPU Vulkan driver in the desktop
   baseline). Files still takes ~2.5 s in Power saver:
   that's GTK's own startup on a slowed CPU. Keeping Nautilus resident would
   make it 0.3 s, but its background service quits after a few idle
   seconds, so that isn't done.
22. **Starting apps before you click.** Settings opens in ~0.1 s, so it
   needs nothing; the slow part is GTK apps (Files, and the file chooser,
   which is Files' own). Two changes. Apps that can run without a window
   (D-Bus-activatable: most GNOME/GTK apps) get *warmed*: resting on a dock
   icon for 150 ms, or pausing on a launcher result, starts the app in the
   background using the command from its D-Bus service file and the same
   Aqua-look environment a real launch uses, so the click only opens a
   window (`Apps.warm`, at most once per app per 8 s; Firefox or kitty
   can't start windowless and are skipped). And the wallpaper pickers now ask
   the portal directly (`scripts/pick.py`) instead of through zenity, which
   paid for a GTK startup of its own first; zenity is the fallback when
   there's no portal. Hovering *Add an image…* or *Choose…* warms the
   chooser. Measured on the Performance profile: Files 0.8 → 0.5 s, the
   picker 1.1 → 0.5 s; the saving grows on a slower (Power saver) CPU.
23. **Typing sounds.** Asked for: Apple-style key clicks, but bubbly. A
   Wayland shell can't see other apps' keystrokes, so the player reads the
   keyboard's input device instead, and only takes the kind of key from
   it. Starting `pw-play` per keystroke would lag ~100 ms, so it keeps one
   `pw-cat` stream and mixes the pops into 5 ms blocks kept 18 ms ahead of
   real time. Two traps on the way: singletons in Quickshell are created on
   first use, so the player only started with the first desktop sound (the
   shell now touches `Sound` at startup); and a player started by a shell
   that then died kept running, so a restart meant double pops (it now asks
   the kernel to end it when its parent dies, and checks its parent too).
24. **Wi-Fi keeps dying.** The AX211 crashed five times in one day, one to
   two hours apart, with Wi-Fi power saving already off. Every dump reads
   `0x0BADCAFE` from the radio module (the CNVR half of the chip), with a
   different firmware assert each time: the radio stops answering, as if it
   lost power. The driver's one restart then fails ("Hardware became
   unavailable during restart") and only a reboot brought it back. No
   trigger lined up (no suspend, charger, roam or Bluetooth event; it's on
   5 GHz), firmware 89 is the newest this driver takes, and the BIOS is from
   2022 (Lenovo only ships updates as Windows .exe files). The fix isn't
   desktop-specific, so it went into Manifest OS (its hardware step, for
   any Intel Wi-Fi card): a udev rule that keeps the card fully powered (no
   runtime suspend, no D3cold), and `manifest-wifi-recover`, a small root
   service that watches the kernel log and, when the driver gives up,
   detaches the card from the PCI bus and re-attaches it, which is what the
   reboot was doing. NetworkManager reconnects by itself.
25. **Mission Center crashed when sorting.** Clicking a column header to
   sort (CPU, largest first) killed it every time. The crash was inside
   GTK's drawing: an inset shadow with a negative blur radius, which GTK
   4.24 refuses to build and then crashes on. AQUA's glass buttons animated
   with a springy curve, `cubic-bezier(.2,1.4,.4,1)`, and the overshoot
   carried the pressed header's shadow blur from 6px past zero on release.
   GTK applies one curve to every animated property, so buttons now use a
   quick ease-out with no overshoot. Found by reproducing it in a small
   GTK program that presses and sorts a column view header in code.
26. **A screen recorder.** Asked for: record the screen, not just screenshot
   it. Built with `wf-recorder` (video) and `pw-record` (sound), joined by
   ffmpeg when you stop, with an AQUA picker, a 3-2-1 bubble, a red light in
   the bar and a "Recording saved" bubble. Three things learned the hard
   way:
   - Recording sound through `wf-recorder` itself, from the default
     microphone, switched the Bluetooth headphones into headset mode and
     dropped their audio. "What's playing" now uses the output's monitor.
   - A VA-API driver file proves nothing: Mesa ships AMD's on this Intel
     laptop. The script encodes a test frame instead.
   - Bash makes background jobs ignore SIGINT, so the recorder is stopped
     with SIGTERM.
27. **A shortcut manager.** Asked for: one human-readable place for AQUA's
   and niri's shortcuts, and a way to change them and make new ones in
   Settings. niri can `include` files and accepts a key defined again in a
   later file, so the binds moved out of `config.kdl` into `shortcuts.kdl`
   unchanged: 73 binds, every comment and group kept. A check confirmed
   they mean exactly what the old block did. A small KDL reader turns the
   file into groups for the page, and writing it back runs `niri validate`
   on a scratch copy first: a clash or an unknown action is refused before
   it can break the config. A catalogue names every action in plain words
   (all 73 of the existing ones got a name). The page was tested end to end
   in a throwaway window on a scratch copy of the config: an edit, a clash
   caught, a new shortcut added.
28. **One capture bar.** Asked for: make the screen recorder and the
   screenshotter one UI. niri's own screenshot UI was swapped for AQUA's:
   the recorder's picker became a bar with a Screenshot | Record switch and
   Area / Screen / Window aims, and screenshots got their own helper
   (`aqua-shot.sh`) and a new synthesized shutter sound.
   - Screenshot mode freezes the screen first, like niri's tool does. The
     shot is cut from that still, so the flash and the floating picture can
     show the instant you press, while the PNG is still being written.
   - niri tells the shell each window's id, workspace and screen but not
     where it is on screen, so Window is a list of the windows you can see,
     not hover-to-pick. niri's `screenshot-window --id` then draws the window
     by itself. Recording a window isn't offered for the same reason.
   - Tested here: the bar on both sides, instant screen and window shots, a
     screen shot and a recording through the bar's button (via IPC), and the
     flash. Area cropping was tested in the helper; dragging an area wasn't
     tried with a real mouse.
29. **The lock screen as the login screen.** Asked for: the first login
   still showed the old screen (tuigreet, a text-mode greeter), so make the
   new lock screen apply there automatically.
   - Quickshell can talk to greetd, and the lock screen's face takes its
     password logic from outside, so the face is reused as-is. The greeter
     asks greetd where the lock asks PAM, and adds power buttons.
   - The greeter user can't read a private home, so the code is copied
     root-owned and the shell keeps a small snapshot of the look in a folder
     only it and the greeter can read.
   - It fails safe: the launcher falls back to the old tuigreet line when
     AQUA's can't start. Manifest OS gained `login.greeter_command`, so
     re-applying a manifest keeps it.
   - Tested: the login screen in a niri nested in a window, against a fake
     greetd socket (a wrong password refused, the right one starting
     `niri-session`, and the greeter quitting), including the installed
     launcher and the installed copy; the `greeter` user can read everything
     it needs, not your home, and can't change the code. Not yet tried: a
     real login through greetd, which happens at the next login.

---

## Status: verified vs. not

**Verified on this machine by screenshot:**

- the wallpaper in all five phases, with particles and light;
- the bar, launcher, control center, calendar and OSD;
- notifications, including the robot;
- all 22 gadgets on the desktop;
- the pets;
- the lock face (via preview);
- the bar's options (bottom, edge to edge, square, compact, tall, auto-hide),
  attached with and without curved corners, framed at the top and bottom,
  a custom widget layout, and the dock switched off and on,
  dock auto-hide, the power menu and its countdown (with a dummy action),
  Keep awake, the per-app mixer, the polkit sheet (opened by `pkexec true`
  and cancelled), emoji, window and clipboard search, the profile picture
  in the control centre, Settings and the login screen;
- night light starting, changing and stopping `wlsunset` (the warmth itself
  can't be screenshotted: it's applied after the framebuffer);
- per-app window rules applied live by niri (opacity, blur, float, border);
- the Gadget Studio (Add, library, editor with preview, untrusted-import
  banner); a custom gadget running live (command line, meter, graph, key,
  LED); export → library round trip; add/remove/list over IPC;
- the Aqua cursor on shell surfaces;
- the Settings window: every page renders, search jumps to a setting, the
  Sound page lists the real speaker, HDMI outputs and microphones; the
  Bluetooth page scans while open and stops when left;
- speakers playing AQUA's sounds after the `sof-firmware` fix;
- kitty and Nautilus themes;
- the niri config validates;
- the installer runs cleanly and idempotently;
- locking and unlocking with a real password (tried by the user);
- the low-battery warnings, pairing a Bluetooth device, and joining a new
  Wi-Fi network with a password (tried by the user);
- gnome-keyring opening at login: the greeter's PAM lines unlock the login
  keyring, and it answers as the default one;
- a wallpaper per screen; the per-screen Display & lock section; AQUA's
  `aqua-outputs.kdl` written, validated and emptied again;
- colours from the wallpaper (Eco turned the accent and blues green, the
  control centre followed), and grey pictures leaving the style alone;
- the keyboard widget's state over IPC, the Caps hint's LED read;
- niri's options: each one accepted by niri 26.04 and read back
  (`tests/niri/check.py`); and in a nested niri, driven through the Settings
  controls, a second keyboard layout, the frame and the gaps taking effect
  and going back; the mouse and touchpad options on a real laptop (tried by
  the user);
- the setup's first page, and "What's new" after a simulated update.

**Not yet verified:**

- The screen-off and sleep timers firing, and authenticating through the
  polkit sheet with a real password.
- The niri custom open/close shaders compiling on every GPU. niri falls back
  to its default animation if a shader fails, and logs it.
- Dolphin/Strawberry with AquaGlass, and Firefox's chrome (needs a Firefox restart).
- **More than one screen**: only one was available. Bars, docks, popups
  and gadgets per screen, moving gadgets, and the positions written for a
  second screen are untested on real hardware. One screen still works, a
  wallpaper per screen was seen to change, and writing `aqua-outputs.kdl`
  (scale) validated and applied.
- Apps saving their logins in the real keyring. Tested in a throwaway one:
  Chromium saves its key under niri, Electron 44 only with the flag.
- Keyboard layouts with more than one layout set (this machine has one);
  Caps Lock reads 0/1 from the LED, but its bubble wasn't seen.
- Key repeat and the Caps Lock key's other jobs on a real keyboard: they
  can't be felt in a nested niri.
- Clicking through the setup's pages: the first page was seen, and the
  rest load without errors.
  The default gadget layout is composed for a ~1645×1028 logical screen;
  on other sizes, drag the gadgets where you like.
- The AquaPod with a real track playing (only the idle state was seen).
- The Aqua look inside apps was seen on Zenity (Tint, Restyle, Full Aqua),
  Nautilus and Kvantum Manager (Sky and Leaf, launched through AQUA), and
  on a test page with a dark menu bar, cards, a form and code in a
  separate headless Firefox at each stage, served over http like a real
  site (the 90% wallpaper backdrop works there); on a Discord-shaped mock
  page; on a mock built from Discord's real class and colour names; and on
  Wikipedia and GitHub at 90%. Discord itself was seen only through your
  screenshots, and Gmail and YouTube weren't tried, and Full Aqua's blanket restyle will
  still break some layouts: that's what
  per-app strength is for. The kitty and foot colours were generated and
  checked as files, not seen on screen. Dolphin, Strawberry and your own
  Firefox were not opened.
- The Aqua look while a window is **focused**, and in "every app" mode. Only
  an unfocused test dialog and terminal were seen, and the opt-in, toggle
  and settings page were checked. The control center's wrapped Aqua button
  row was not looked at.
- The PIN and passkey prompts when pairing a Bluetooth device.
- `noctalia-qs` crashed (SIGSEGV) a few times during rapid live reloads.
  It warns it was built against Qt 6.11 while the system has 6.12; a
  rebuild (`paru -S --rebuild noctalia-qs`) is the likely fix.
- Clicks in the Studio and the gadget right-click menu were not driven by
  an automated test (the views were opened over IPC); the import review
  sheet hasn't been seen on screen.
- `noctalia-qs` warns it was built against Qt 6.11 while the system has
  Qt 6.12. Rebuilding the package fixes the warning; nothing is visibly broken.

**Ideas not built yet:**

- more wallpaper collections (Paradise / Digital / Tropical): drop photos in `wallpapers/src`;
- per-app Kvantum overrides.

---

## Credits and licences

**AQUA is MIT-licensed** (see `LICENSE` and `NOTICE`). Two parts keep their own licences:
the code ported from noctalia-shell (MIT, `LICENSES/noctalia-shell-MIT.txt`)
and the Kvantum theme `apps/kvantum/AquaGlass/` (GPL-3.0-or-later, as a
derivative of KvRoughGlass; `LICENSES/GPL-3.0-or-later.txt`).

- **Code, shaders, sounds, cursors and SVG assets:** written for this project.
- **Wallpaper photos:** supplied by the user and **not distributed**; they are kept out of git.
  The style photos are the user's too, with their own licences (some CC0,
  some CC BY 4.0 needing credit); `wallpapers/styles.sh` copies each one's
  credit into its set's `meta.json`.
- **Fonts:** Open Sans and Nunito (OFL), JetBrains Mono Nerd Font (OFL/MIT).
- **Icons and themes:** Papirus icons (GPL-3). Kvantum AquaGlass is derived
  from KvRoughGlass by Pedram Pourang (GPL-3).
- **Weather:** [wttr.in](https://wttr.in).
- **noctalia-shell** ([noctalia-dev/noctalia-shell](https://github.com/noctalia-dev/noctalia-shell)),
  MIT licence, Copyright (c) 2025 noctalia-dev. Ported: the settings
  window's structure (sidebar, search-to-setting with highlight, sub-tabs,
  keyboard navigation), `BluetoothService`, the Bluetooth settings page's
  layout, the audio device switching approach, and
  `scripts/bluetooth-pair.py` (modified to never auto-confirm passkeys).
  The ported files carry the notice in their headers; the full licence
  text is in `LICENSES/noctalia-shell-MIT.txt`.
- **Emoji pets:** Noto Color Emoji (OFL).
