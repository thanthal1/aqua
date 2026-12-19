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
    // history and popups are Repeater models, so they hold plain data only:
    // {key, id, app, icon, summary, body, image, time (ms), urgency,
    //  actions: [{id, text}]}. The live Notification and its action objects
    // stay in `live`, keyed the same way, which nothing displays.
    // Putting the live objects in the model data crashed the shell: Qt had to
    // convert them for every popup row, and on a Qt that doesn't match the
    // one quickshell was built against, that conversion segfaults (niri's
    // "Screenshot captured" notification took it down).
    property var history: []
    property var popups: []
    property int unread: 0
    readonly property var live: ({})
    property int nextKey: 1
    signal arrived(var item)

    function forget(key) {
        const l = live[key]
        if (l) { try { l.notif.dismiss() } catch (e) {} }
        delete live[key]
    }
    function dismiss(item) {
        if (!item) return
        forget(item.key)
        history = history.filter(h => h.key !== item.key)
        popups = popups.filter(p => p.key !== item.key)
    }
    function hidePopup(item) { if (item) popups = popups.filter(p => p.key !== item.key) }
    function clear() {
        for (const h of history) forget(h.key)
        history = []; popups = []; unread = 0
    }
    function invoke(item, action) {
        const l = item ? live[item.key] : null
        const a = l ? l.actions.find(x => x.identifier === action.id) : null
        if (a) { try { a.invoke() } catch (e) {} }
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
            const key = n.nextKey++
            const acts = Array.from(notif.actions || [])
            const item = {
                key: key, id: notif.id, app: String(notif.appName || ""), icon: String(notif.appIcon || ""),
                summary: String(notif.summary || ""), body: String(notif.body || ""), image: String(notif.image || ""),
                time: Date.now(), urgency: Number(notif.urgency),
                actions: acts.map(x => ({ id: String(x.identifier), text: String(x.text) }))
            }
            n.live[key] = { notif: notif, actions: acts }
            notif.closed.connect(() => { n.popups = n.popups.filter(p => p.key !== key); delete n.live[key] })
            const kept = [item].concat(n.history)
            for (const old of kept.slice(60)) n.forget(old.key)
            n.history = kept.slice(0, 60)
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
