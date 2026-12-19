pragma Singleton
import QtQuick
import Quickshell

// Session actions shared by the launcher, control center and lock screen.
Singleton {
    property bool locked: false
    function lock() { locked = true }
    function logout() { Quickshell.execDetached(["niri", "msg", "action", "quit", "--skip-confirmation"]) }
    function suspend() { lock(); Quickshell.execDetached(["sh", "-c", "sleep 1; systemctl suspend"]) }
    function reboot() { Quickshell.execDetached(["systemctl", "reboot"]) }
    function poweroff() { Quickshell.execDetached(["systemctl", "poweroff"]) }
}
