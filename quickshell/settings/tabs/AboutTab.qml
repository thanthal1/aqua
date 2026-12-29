import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.core
import qs.components
import qs.services
import qs.settings

ColumnLayout {
    spacing: 18
    Component.onCompleted: if (!Updates.current) Updates.check()
    // the login screen's root-owned copy (aqua-greeter-install.sh): is it this version?
    Process {
        id: loginCopy
        property bool stale: false
        running: true
        command: ["sh", "-c", "i=/usr/local/share/aqua/quickshell; [ -f $i/greeter.qml ] || exit 0; for f in greeter.qml lock core services components scripts; do diff -rq \"$1/$f\" \"$i/$f\" >/dev/null 2>&1 || exit 7; done", "sh", Quickshell.shellDir]
        onExited: code => stale = code === 7
    }
    SettingsSection {
        SettingRow { key: "about"; label: "AQUA"; description: "A Frutiger Aero desktop for niri, built on Quickshell. Glass, water, light and a lot of bubbles."
            GlossOrb { width: 56; height: 56; glyph: "󰖌"; glyphSize: 26; mouseArea.enabled: false } }
        SettingRow { label: "Files"; description: "Settings: ~/.config/aqua/settings.json · Gadgets: ~/.config/aqua/desktop-gadgets.json · Window rules: ~/.config/niri/aqua-rules.kdl · niri options: ~/.config/niri/aqua-options.kdl"
            StudioButton { glyph: "󰉋"; text: "Open folder"; onClicked: Quickshell.execDetached(["xdg-open", Config.dir]) } }
        SettingRow { key: "updates"; label: "Version"
            description: Updates.checking ? "Checking…"
                : Updates.updating ? "Updating… the shell restarts when it's done."
                : !Updates.current ? "Not checked yet."
                : Updates.dirty ? Updates.current + ". This copy has changes of its own, so it isn't updated."
                : Updates.available ? Updates.current + ". " + (Updates.channel === "release" ? "AQUA " + Updates.latest + " is out." : "New commits on main.")
                : Updates.current + ", the newest" + (Updates.channel === "release" ? " release." : " on main.")
                  + (Updates.message ? "  " + Updates.message : "")
            RowLayout {
                spacing: 8
                StudioButton { glyph: "󰑓"; text: "Check"; visible: !Updates.available; enabled: !Updates.checking && !Updates.updating; onClicked: Updates.check() }
                StudioButton { glyph: "󰚰"; text: "Update"; visible: Updates.available && !Updates.dirty; enabled: !Updates.updating; onClicked: Updates.update() }
            }
        }
        SettingRow { key: "loginCopy"; label: "Login screen"; visible: loginCopy.stale
            description: "It runs its own copy of AQUA, and that copy is older than this one. To update it, run in a terminal:  " + Quickshell.shellDir.replace(/^\/home\/[^/]+/, "~") + "/scripts/aqua-greeter-install.sh  with sudo."
            StudioButton { glyph: "󰆏"; text: "Copy command"; onClicked: Quickshell.clipboardText = "sudo " + Quickshell.shellDir + "/scripts/aqua-greeter-install.sh" } }
        SettingRow { key: "whatsNew"; label: "What's new"; description: "The release notes (CHANGELOG.md)."
            StudioButton { glyph: "󰚰"; text: "Show"; onClicked: Ui.whatsNew = true } }
        SettingRow { label: "Updates from"; description: "Releases are tested versions. Main gets every change as it's made, and can break."
            Choice { options: [{ v: "release", t: "Releases" }, { v: "main", t: "Main" }]; value: Updates.channel || "release"; onPicked: v => Updates.setChannel(v) } }
        SettingRow { label: "Look for updates"; description: "Once a day, with a notification when a release is out."
            AquaSwitch { checked: Config.data.updateCheck; onToggled: Config.set("updateCheck", !checked) } }
        SettingRow { key: "autoUpdate"; label: "Update by itself"; visible: Config.data.updateCheck
            description: "Installs a new version when you've left the computer alone for 3 minutes. The shell restarts (your windows stay), never while the screen is locked."
            AquaSwitch { checked: Config.data.autoUpdate; onToggled: Config.set("autoUpdate", !checked) } }
        SettingRow { label: "Go back"; description: "Undo the last update, if it brought trouble."; visible: Updates.canRollback
            StudioButton { glyph: "󰕍"; text: "Previous version"; enabled: !Updates.updating; onClicked: Updates.rollback() } }
        SettingRow { label: "Design log"; description: "Everything that was done to get here, and why."
            StudioButton { glyph: "󰈙"; text: "README"; onClicked: Quickshell.execDetached(["xdg-open", Quickshell.shellDir + "/../README.md"]) } }
    }
    SettingsSection {
        title: "Credits"
        SettingRow { label: "noctalia-shell"; description: "The Settings window's structure (sidebar, search that highlights a setting, sub-tabs) and the Bluetooth service and pairing helper are ported from noctalia-shell. MIT licence, Copyright (c) 2025 noctalia-dev." }
        SettingRow { label: "Quickshell"; description: "The toolkit the whole shell is built on (Arch's own quickshell package, or the noctalia-qs build)." }
        SettingRow { label: "niri"; description: "The scrollable-tiling compositor underneath." }
    }
}
