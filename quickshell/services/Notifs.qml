pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.core
import qs.services

// The notification daemon (replaces mako). Keeps a history for the
// Control Center, a short list of live popups, and pings the sound scheme.
Singleton {
    id: n
    property var history: []      // newest first: {id, app, icon, summary, body, image, time, urgency, notif}
    property var popups: []
    property int unread: 0
    signal arrived(var item)

    function dismiss(item) {
        if (item.notif && item.notif.dismiss) { try { item.notif.dismiss() } catch (e) {} }
        history = history.filter(h => h !== item)
        popups = popups.filter(p => p !== item)
    }
    function hidePopup(item) { popups = popups.filter(p => p !== item) }
    function clear() {
        for (const h of history) if (h.notif) { try { h.notif.dismiss() } catch (e) {} }
        history = []; popups = []; unread = 0
    }
    function invoke(item, action) {
        try { action.invoke() } catch (e) {}
        hidePopup(item)
    }

    NotificationServer {
        id: server
        keepOnReload: false
        actionsSupported: true
        imageSupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        persistenceSupported: true
        onNotification: notif => {
            notif.tracked = true
            const item = {
                id: notif.id, app: notif.appName, icon: notif.appIcon, summary: notif.summary,
                body: notif.body, image: notif.image, time: new Date(), urgency: notif.urgency,
                actions: notif.actions, notif: notif
            }
            notif.closed.connect(() => { n.popups = n.popups.filter(p => p !== item) })
            n.history = [item].concat(n.history).slice(0, 60)
            n.unread += 1
            Stats.notificationsSeen += 1
            if (!Ui.dnd || notif.urgency === NotificationUrgency.Critical) {
                n.popups = n.popups.concat([item]).slice(-4)
                Sound.play("notify")
            }
            n.arrived(item)
        }
    }
}
