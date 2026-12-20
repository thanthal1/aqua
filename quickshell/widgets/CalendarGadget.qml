import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import qs.core
import qs.services
import qs.components

// Desk calendar: a tear-off pad clipped into a glossy plastic stand, with
// silver rings binding the top.
Gadget {
    id: g
    name: "calendar"
    width: 156; height: 196
    glass: false
    SystemClock { id: clock; precision: SystemClock.Minutes }
    // stand
    AeroBody {
        x: 0; y: g.height - 44; width: g.width; height: 44
        kind: "rounded"; radius: Theme.r(18)
        color: Theme.mix(Theme.accent, Theme.ocean, 0.4)
        specularHeight: 0.5
        Text {
            x: (parent.width - width) / 2; y: parent.height * 0.52
            text: Qt.formatDate(clock.date, "yyyy")
            font.family: Theme.fontDisplay; font.weight: Font.Black; font.pixelSize: 11; font.letterSpacing: 3
            color: Theme.alpha(Theme.text, 0.45); style: Text.Sunken; styleColor: Qt.rgba(0, 0.1, 0.3, 0.35)
        }
    }
    // the pad (a few sheets peeking out underneath)
    Repeater {
        model: 2
        Rectangle {
            required property int index
            x: 12 + (2 - index) * 1.5; y: 14 + (2 - index) * 2.5
            width: g.width - 24; height: g.height - 58; radius: Theme.r(14)
            color: index ? "#F2FAFF" : "#DDEFF9"; border.width: 1; border.color: Qt.rgba(0.6, 0.8, 0.9, 0.6)
        }
    }
    Rectangle {
        id: page
        x: 12; y: 14; width: g.width - 24; height: g.height - 62; radius: Theme.r(14)
        clip: true
        gradient: Gradient { GradientStop { position: 0; color: "#FFFFFF" } GradientStop { position: 1; color: "#EAF7FF" } }
        border.width: 1; border.color: Qt.rgba(0.6, 0.8, 0.9, 0.8)
        layer.enabled: true
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Qt.rgba(0, 0.15, 0.35, 0.45); shadowBlur: 0.4; shadowVerticalOffset: 3 }
        Rectangle {
            width: parent.width; height: 36
            gradient: Gradient { GradientStop { position: 0; color: Qt.lighter(Theme.accent, 1.25) } GradientStop { position: 1; color: Theme.ocean } }
            Rectangle { x: 6; y: 3; width: parent.width - 12; height: 13; radius: Theme.r(7); color: Qt.rgba(1, 1, 1, 0.35) }
            Text { anchors.centerIn: parent; anchors.verticalCenterOffset: 3; text: Qt.formatDate(clock.date, "MMMM")
                font.family: Theme.fontDisplay; font.weight: Font.Black; font.pixelSize: 15; color: Theme.text
                style: Text.Raised; styleColor: Qt.rgba(0, 0.2, 0.5, 0.5) }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter; y: 34
            text: clock.date.getDate()
            font.family: Theme.fontDisplay; font.pixelSize: 64; font.weight: Font.Black
            color: Theme.ocean
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 7
            text: Qt.formatDate(clock.date, "dddd")
            font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.teal; font.weight: Font.DemiBold
        }
    }
    // binding rings: little chrome loops through the top of the pad
    Repeater {
        model: 5
        Rectangle {
            required property int index
            x: 24 + index * 24; y: 5; width: 6; height: 17; radius: Theme.r(3)
            gradient: Gradient { orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "#8CA6BA" } GradientStop { position: 0.45; color: "#FFFFFF" } GradientStop { position: 1; color: "#6F8BA2" } }
            border.width: 0.6; border.color: Qt.rgba(0.25, 0.4, 0.55, 0.6)
        }
    }
}
