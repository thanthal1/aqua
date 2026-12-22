import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import qs.components

// The power menu: five big glass orbs over a dimmed screen. Keys 1–5 pick,
// Esc closes. Restart, shut down and log out count down first (Session.ask),
// with "Now" and "Cancel"; Enter is "Now", Esc cancels.
PanelWindow {
    id: w
    required property var modelData
    screen: modelData
    readonly property bool primary: Quickshell.screens.length < 2 || modelData === Quickshell.screens[0]
    visible: Session.menu || sheet.opacity > 0.01

    WlrLayershell.namespace: "aqua-session"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: Session.menu && primary ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    BackgroundEffect.blurRegion: Region {
        x: sheet.x; y: sheet.y; width: sheet.width; height: sheet.height; radius: Theme.r(40)
    }

    readonly property var actions: [
        { id: "lock",     t: "Lock",      g: "󰌾", c: Theme.accent },
        { id: "suspend",  t: "Sleep",     g: "󰒲", c: Theme.sky },
        { id: "logout",   t: "Log out",   g: "󰍃", c: Theme.lime },
        { id: "reboot",   t: "Restart",   g: "󰜉", c: Theme.mint },
        { id: "poweroff", t: "Shut down", g: "󰐥", c: Theme.coral }
    ]

    // dim, and a click outside closes
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0.04, 0.1, Session.menu ? 0.45 : 0)
        Behavior on color { ColorAnimation { duration: Theme.normal } }
        MouseArea { anchors.fill: parent; onClicked: Session.close() }
    }

    GlassPanel {
        id: sheet
        width: Session.pending ? 520 : row.implicitWidth + 80
        height: 300
        Behavior on width { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
        anchors.centerIn: parent
        radius: Theme.r(40)
        opacity: Session.menu ? 1 : 0
        scale: Session.menu ? 1 : 0.92
        Behavior on opacity { NumberAnimation { duration: Theme.fast } }
        Behavior on scale { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutBack } }
        MouseArea { anchors.fill: parent }

        Item {
            id: keys
            focus: Session.menu
            Keys.onPressed: e => {
                if (e.key === Qt.Key_Escape) { if (Session.pending) Session.cancel(); else Session.close(); e.accepted = true }
                else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && Session.pending) { Session.now(); e.accepted = true }
                else if (!Session.pending && e.key >= Qt.Key_1 && e.key <= Qt.Key_5) {
                    Sound.play("toggle"); Session.ask(w.actions[e.key - Qt.Key_1].id); e.accepted = true
                }
            }
        }

        // the choices
        Column {
            anchors.centerIn: parent
            spacing: 22
            visible: !Session.pending
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Goodbye for now, " + UserInfo.first + "?"
                display: true; size: 24; font.weight: Font.Bold
            }
            Row {
                id: row
                spacing: 26
                anchors.horizontalCenter: parent.horizontalCenter
                Repeater {
                    model: w.actions
                    Column {
                        required property var modelData
                        required property int index
                        spacing: 8
                        GlossOrb {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 86; height: 86
                            color: modelData.c; color2: Theme.mix(modelData.c, Theme.abyss, 0.5)
                            glyph: modelData.g; glyphSize: 34
                            sound: "toggle"
                            onClicked: Session.ask(modelData.id)
                        }
                        Label { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.t; size: 14; font.weight: Font.DemiBold }
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 22; height: 20; radius: Theme.r(6)
                            color: Qt.rgba(1, 1, 1, 0.14); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.35)
                            Label { anchors.centerIn: parent; text: index + 1; size: 11; color: Theme.textDim }
                        }
                    }
                }
            }
        }

        // the countdown
        ColumnLayout {
            anchors.centerIn: parent
            spacing: 18
            visible: Session.pending !== ""
            Item {
                id: dial
                Layout.alignment: Qt.AlignHCenter
                width: 120; height: 120
                readonly property real part: Session.left / Math.max(1, Config.data.sessionCountdown)
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: Qt.rgba(1, 1, 1, 0.18); strokeWidth: 8; fillColor: "transparent"
                        PathAngleArc { centerX: 60; centerY: 60; radiusX: 54; radiusY: 54; startAngle: -90; sweepAngle: 360 }
                    }
                    ShapePath {
                        strokeColor: Session.pending === "poweroff" ? Theme.coral : Theme.accent
                        strokeWidth: 8; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                        PathAngleArc { centerX: 60; centerY: 60; radiusX: 54; radiusY: 54; startAngle: -90; sweepAngle: 360 * dial.part }
                    }
                }
                Label { anchors.centerIn: parent; text: Session.left; display: true; size: 44; font.weight: Font.Bold }
            }
            Label {
                Layout.alignment: Qt.AlignHCenter
                text: (Session.names[Session.pending] || "") + " in " + Session.left + " second" + (Session.left === 1 ? "" : "s") + "…"
                size: 16
            }
            Row {
                Layout.alignment: Qt.AlignHCenter
                spacing: 12
                StudioButton { glyph: "󰅖"; text: "Cancel  (Esc)"; onClicked: Session.cancel() }
                StudioButton { glyph: "󰐊"; text: "Now  (Enter)"; primary: true; onClicked: Session.now() }
            }
        }
    }
}
