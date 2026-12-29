import QtQuick
import qs.core
import qs.services

// A SettingRow for one of niri's options (services/NiriOptions). When your
// own niri config sets it after AQUA does, it can only be changed there, so
// the row says so and stands still.
SettingRow {
    id: nr
    property string option: key
    property string about: ""
    readonly property string elsewhere: NiriOptions.locked[option] || ""
    readonly property var value: NiriOptions.get(option)
    function set(v) { NiriOptions.set(option, v) }
    enabled: elsewhere === "" && NiriOptions.included && NiriOptions.ready
    opacity: enabled ? 1 : 0.55
    description: elsewhere ? "Set in your own niri config (" + elsewhere + "), so it can only be changed there." : about
}
