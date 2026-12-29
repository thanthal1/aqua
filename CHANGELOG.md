# What's new in AQUA

The newest release is at the top. After an update, AQUA shows you the notes
for the releases you hadn't seen (Settings › About shows them again).

## v0.2.12

- **Mouse, touchpad and keyboard settings, no config file needed.** A new
  page, Settings › Mouse & keyboard: whether pointing at a window is enough
  to use it, pointer and scrolling speed, natural scrolling, tapping,
  left-handed, keyboard layouts, what Caps Lock does, key repeat and more.
- **More say over windows.** Settings › Windows has frames (and their width
  and colour), shadows, apps' own title bars, the space between windows, how
  wide new ones open, centring, tabs, the corners that open the overview, and
  the speed of window animations.
- They show what your niri config already says and only change what you touch.
  *Put these back* undoes a page.
- **Wallpapers have no water unless somebody says so.** Fish and jellyfish
  used to swim in the lower half of any picture. Now only AQUA's own
  wallpapers, which know their water, start with it. For yours, turn it on in
  Settings › Appearance › Fit, framing and water.
- The water level has a slider there too, besides the line you drag, and
  *Reset water* puts one of AQUA's own wallpapers back as it came.
- The login screen can be set up on Fedora and Debian too, and it takes your
  keyboard, mouse and touchpad settings along (`./install.sh --greeter`).

## v0.2.11

- **Tell AQUA where a wallpaper's water is.** Settings › Appearance › Fit,
  framing and water: drag a line to the water's surface, or choose All
  underwater or No water. The fish, the jellyfish, the light on the water and
  the bubbles keep to it, on each wallpaper separately.
- The water, the sparkles and the splashes now stay with the picture when you
  zoom or move it, and each screen goes by its own wallpaper.
- The two photos that come with AQUA know their water: the wreck is all
  underwater, and Lofoten's is too shallow for fish.
- **About half the work for the graphics chip.** Everything that moves by
  itself now moves on one shared beat, so the screen is redrawn 30 times a
  second for it instead of up to 90. Measured on one laptop with a 90 Hz
  screen, with Full and Standard, on the open desktop and behind windows.
  Hovers, windows and a pet in your hand are as smooth as before.
- The pets are part of the wallpaper now. They pass under gadgets instead of
  over them, and you can see them in the overview.
- The bar's little motions (the start button's ring, the workspace's glow, the
  sun, the battery's bubbles) play while you point at the bar.

## v0.2.10

- **New desktop pets.** Animated, glossy animals (Microsoft's Fluent Emoji)
  instead of plain emoji, and each belongs somewhere now: the fish and the
  jellyfish in the wallpaper's water, the cat and the penguin on the ground,
  the frog behind the dock. The cat bounds along the dock and leaps for the
  cursor. The robot and the climber are new too.
- **You can play with them.** Click or stroke them, or pick them up and throw
  them. Click in the water to feed the fish, keep the cursor still for the
  butterfly to land on it, and try to catch the frog. They dance to music and
  react to each other. Right-click one for its settings.
- **The desktop itself takes clicks now.** niri gave the wallpaper no input
  at all while it sat in the overview's backdrop, so popping bubbles, the
  cursor's bubble trail and right-clicking the desktop for the Gadget Studio
  did nothing. A clear layer above it takes them now.
- The dock no longer catches clicks well above its icons.
- All pets move in one step, so they add next to nothing to the cost.
- Artists can change a pet without code: see "Drawing a pet" in the README,
  and `scripts/pet-sheet.py`.

## v0.2.9

- The control center's effects tile now steps through Full, Standard and
  Reduced. It could only switch Reduced on and off. Hold it for its settings.
- **Standard effects cost about half as much.** Bubbles, leaves, embers,
  droplets and fireflies made the whole wallpaper redraw at the screen's full
  rate. They now move together with the light on the water, about 30 times a
  second, in groups of up to three.
- The light no longer draws every step twice, which helps Reduced too.

## v0.2.8

- **The desktop no longer freezes behind your windows, unless you want it
  to.** It now follows Settings › General › Effects. Full keeps everything
  moving. Standard is a middle ground: the wallpaper keeps moving, while the
  bubbles, gadgets and pets rest. Reduced holds it all still, for the most
  left over. A full-screen game or video rests everything at any level.
- Reduced effects now also stops the jellyfish, the frog and the aquarium's
  fish, which used to carry on.

## v0.2.7

- **Arrange the control center yourself.** The pencil at its top lets you
  drag, resize, remove and add tiles, then save. There are three new ones to
  add: microphone, next wallpaper and clipboard. Volume and brightness are
  separate now, and brightness hides on computers without a backlight.
- Escape closes the control center.
- **Reduced effects is its own switch.** It's a tile in the control center
  that calms AQUA and leaves more for games, on any computer. Until now the
  quick way there was Power saver, which also slows the computer itself.
  Settings › General › Performance is now called Effects, with Reduced,
  Standard and Full in place of Eco, Balanced and Max. Your choice is kept.
- **Less work in the background.** AQUA looked at every wallpaper's
  thumbnail again twice a minute, whether or not anything had changed. With
  75 wallpapers that took more CPU than the rest of the idle shell. Now only
  new or changed pictures are looked at.
- New wallpapers and styles are looked for when you open Settings and while
  it's open, not all day long.
- The launcher keeps the results that still match as you type.

## v0.2.6

- **Shortcuts answer at once.** A key press reaches the shell in about 3 ms
  instead of 64: a small script (`aqua-do.sh`) passes it on, where a whole
  program used to start each time, volume keys included. Your existing
  shortcuts are switched over once; the old file is kept as
  `shortcuts.kdl.pre-direct`.
- **Terminals open faster.** One kitty waits in the background, so a new
  window takes a fifth of the time. It uses about 80 MB of memory, and all
  kitty windows now share one program. Settings › General › Keep the
  terminal ready turns the waiting one off.

## v0.2.5

- **Far less work in the background.** With a window over the desktop and
  Power saver on, the shell went from 28% of a CPU core to 2%. The
  wallpaper, gadgets and pets now rest while windows cover them, and carry
  on when you can see them.
- Eco (and Power saver) now really pauses the wallpaper's bubbles, fireflies,
  rain and snow, as its setting says. A click still pops some.
- The bar's small motions, the AquaPod's spectrum, the calendar and the lock
  screen's preview no longer run when there's nothing to show.
- CPU, memory, network and brightness are read without starting programs.
- The spectrum moves only while a media player is playing.

## v0.2.4

- **Apps remember your logins.** `./install.sh --packages` installs
  gnome-keyring, where apps save them, and your login password unlocks it.
  AQUA tells Electron apps (Discord, VS Code and the like) to use it, which
  they don't do by themselves on niri. If you have AQUA already, run
  `./install.sh --packages --greeter`, log out and in, then sign in to your
  apps once more.

## v0.2.3

- **An empty desktop to start with.** New installs have no gadgets until you
  add some in the Gadget Studio (Mod+Shift+G). Your own desktop stays as it is.
- **Your keyboard layout.** New installs and the login screen use the system's
  layout instead of always US.

## v0.2.2

- **Readable windows.** The welcome and What's new windows are solid frosted
  glass. Before, they were clear whenever they had focus.
- **Lock screen.** Restart and Shut down are there too, not just on the login
  screen. They ask for a second click, since your apps are still open.
- **Login screen.** It runs its own copy of AQUA, which updates don't touch.
  Settings › About now says when that copy is behind and how to update it. If
  you don't see the desktop picker there, run `./install.sh --greeter`.

## v0.2.1

- **Fedora, Ubuntu and Debian.** `./install.sh --packages` now installs with
  dnf and apt (zypper too, untested) as well as pacman. It builds Quickshell
  and niri from source where a distro doesn't package them
  (`scripts/aqua-build.sh`), and fetches the fonts it lacks. Tested with full
  installs in clean Ubuntu 26.04 and Fedora 42.

## v0.2.0

- **More than one screen.** The bar, the dock and the wallpaper are chosen per
  screen. Popups open on the screen you clicked, gadgets can move between
  screens, and the pets live on the main one.
- **Displays.** Settings › Display & lock now has resolution, scale, rotation and
  layout for each screen, plus on/off for extra ones. AQUA writes them to
  `~/.config/niri/aqua-outputs.kdl` and checks them with `niri validate` first.
  Screens your own `config.kdl` sets are left alone.
- **Keyboard.** A bar widget shows your layout (click it for the next one) and
  Caps Lock. A bubble pops up when either changes, and the lock and login
  screens warn you when Caps Lock is on.
- **Colours from the wallpaper.** Turn it on in Appearance and the accent and
  blues follow your wallpaper. The Aqua look in apps follows them too.
- **First-run setup.** A new install starts with a short welcome: style, bar,
  dock and a few extras.
- **What's new.** This window.

## v0.1.0

The first release you can share: AQUA runs on plain Arch with upstream
Quickshell, updates itself from tagged releases (with rollback), can be
uninstalled, and comes with two wallpapers.
