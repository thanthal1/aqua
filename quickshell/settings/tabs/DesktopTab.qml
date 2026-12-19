import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services
import qs.components
import qs.settings

ColumnLayout {
    id: tab
    property int sub: 0
    spacing: 18

    // ── gadgets ─────────────────────────────────────────────────────────
    SettingsSection {
        visible: tab.sub === 0
        title: "Gadgets"
        SettingRow { key: "gadgets"; label: "Show gadgets"; description: GadgetStore.model.count + " on the desktop. Mod+G toggles them."
            AquaSwitch { checked: Ui.gadgets; onToggled: Ui.gadgets = !Ui.gadgets } }
        SettingRow { key: "studio"; label: "Gadget Studio"; description: "Add, remove and build gadgets, and import or export them as JSON."
            StudioButton { glyph: "󰖲"; text: "Open Studio"; primary: true; onClicked: Ui.openStudio("add") } }
        SettingRow { label: "Tidy up"; description: "Put the built-in gadgets back where they started."
            StudioButton { glyph: "󰕰"; text: "Tidy"; onClicked: GadgetStore.tidy() } }
    }

    // ── pets ────────────────────────────────────────────────────────────
    SettingsSection {
        visible: tab.sub === 1
        title: "Desktop pets"
        description: "They live on the desktop, under your windows."
        SettingRow { key: "pets"; visible: false }
        Repeater {
            model: [
                { k: "jellyfish", t: "Jellyfish", d: "Pulses upward, drifts down, and flees the cursor" },
                { k: "fish", t: "Fish", d: "A school that crosses above the dock now and then" },
                { k: "frog", t: "Frog", d: "Lives on the dock, hops about and croaks bubbles" },
                { k: "penguin", t: "Penguin", d: "Waddles along the shoreline" },
                { k: "cat", t: "Cat", d: "Chases the cursor, naps by the dock otherwise" },
                { k: "butterfly", t: "Butterfly", d: "An occasional fluttering flight across the screen" },
                { k: "robot", t: "Robot", d: "Pops in to read out new notifications" },
                { k: "climber", t: "Climber", d: "A bubble blob that climbs the screen edge and slips" }
            ]
            SettingRow {
                required property var modelData
                label: modelData.t; description: modelData.d
                AquaSwitch { checked: Config.data.pets[modelData.k] !== false; onToggled: Config.setIn("pets", modelData.k, !checked) }
            }
        }
    }

    // ── world clocks ────────────────────────────────────────────────────
    SettingsSection {
        visible: tab.sub === 2
        title: "World clocks"
        description: "Shown on the World time gadget (up to four)."
        SettingRow { key: "worldClocks"; visible: false }
        Repeater {
            model: (Config.data.worldClocks || []).length
            RowLayout {
                id: wc
                required property int index
                readonly property var c: Config.data.worldClocks[index] || ({ name: "", tz: "" })
                Layout.fillWidth: true; spacing: 8
                function save(k, v) {
                    const l = JSON.parse(JSON.stringify(Config.data.worldClocks)); l[wc.index][k] = v; Config.set("worldClocks", l)
                }
                AquaField { Layout.preferredWidth: 180; text: wc.c.name; placeholder: "City"; onFocusedChanged: if (!focused && text !== wc.c.name) wc.save("name", text) }
                AquaField { Layout.fillWidth: true; mono: true; text: wc.c.tz; placeholder: "Area/City, e.g. Asia/Tokyo"; onFocusedChanged: if (!focused && text !== wc.c.tz) wc.save("tz", text.trim()) }
                MiniKey { glyph: "󰅖"; danger: true; onClicked: { const l = JSON.parse(JSON.stringify(Config.data.worldClocks)); l.splice(wc.index, 1); Config.set("worldClocks", l) } }
            }
        }
        StudioButton { glyph: "󰐕"; text: "Add a city"; visible: (Config.data.worldClocks || []).length < 4
            onClicked: { const l = JSON.parse(JSON.stringify(Config.data.worldClocks || [])); l.push({ name: "Paris", tz: "Europe/Paris" }); Config.set("worldClocks", l) } }
    }
}
