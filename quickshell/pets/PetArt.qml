pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// What each sheet in assets/pets holds (pets.json): cell size, columns,
// speed and which frames make up which action. See "Drawing a pet" in the
// README; new artwork needs no code.
Singleton {
    readonly property var sheets: { try { return JSON.parse(file.text()) } catch (e) { console.warn("pets.json:", e); return {} } }
    FileView { id: file; path: Quickshell.shellDir + "/assets/pets/pets.json"; blockLoading: true }
}
