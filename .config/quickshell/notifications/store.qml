pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Singleton {
  id: store

  readonly property int historyMax: 100
  readonly property var server: srv
  property var history: []

  // do not disturb: notifications still land in history, they just skip the popups.
  // Resets to off when the shell restarts.
  property bool dnd: false
  readonly property bool dndAllowCritical: true   // false = silence critical ones too

  function push(n): void {
    history = [{ summary: n.summary, body: n.body, urgency: n.urgency }, ...history]
      .slice(0, historyMax)
  }

  function clear(): void {
    history = []
    for (const n of [...srv.trackedNotifications.values]) n.dismiss()
  }

  NotificationServer {
    id: srv
    onNotification: n => {
      // an untracked notification is dropped by the server, so no popup is made
      const muted = store.dnd && !(store.dndAllowCritical && n.urgency === NotificationUrgency.Critical)
      if (!muted) n.tracked = true
      store.push(n)
    }
  }
}
