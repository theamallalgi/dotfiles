import QtQuick
import Quickshell
import Quickshell.Services.UPower

Scope {
  id: root

  readonly property var bat: UPower.displayDevice
  readonly property int pct: Math.round(bat.percentage * 100)
  readonly property bool discharging: bat.state === UPowerDeviceState.Discharging

  // 0 = fine, 1 = 50% or below, 2 = 20% or below, 3 = 10% or below
  readonly property int level: pct <= 10 ? 3 : pct <= 20 ? 2 : pct <= 50 ? 1 : 0

  property int lastLevel: 0           // worst level already announced this discharge
  property bool seen: false           // first reading taken
  property bool wasDischarging: false // charger state at the previous reading

  // kind: normal | success | warning (urgency "critical" always renders red)
  function notify(urgency: string, kind: string, title: string, body: string): void {
    Quickshell.execDetached([
      "notify-send", "-u", urgency, "-h", `string:x-kind:${kind}`, title, body
    ])
  }

  function evaluate(): void {
    if (!bat.ready || !bat.isPresent) return

    // first reading: record the state, announce nothing
    if (!seen) {
      seen = true
      wasDischarging = discharging
    } else if (discharging !== wasDischarging) {
      wasDischarging = discharging

      if (discharging)
      notify("normal", "warning", "CHARGER UNPLUGGED", `${pct}% OF BATTERY REMAINING.`)
      else
      notify("normal", "success", "CHARGER CONNECTED", `BATTERY CHARGING AT ${pct}%.`)
    }

    // charger in: reset so the next discharge announces again
    if (!discharging) {
      lastLevel = 0
      return
    }

    if (level < lastLevel) lastLevel = level  // percentage went back up
    if (level <= lastLevel) return

    lastLevel = level

    if (level === 1)
      notify("normal", "warning", "LOW BATTERY", `${pct}% OF BATTERY REMAINING.`)
    else if (level === 2)
      notify("critical", "crit", "VERY LOW BATTERY", `${pct}% OF BATTERY REMAINING.\nPLUG IN YOUR CHARGER.`)
    else
      notify("critical", "crit", "BATTERY CRITICAL", `${pct}% OF BATTERY REMAINING.\nYOUR COMPUTER WILL SHUT DOWN SOON.`)
  }

  onPctChanged: evaluate()
  onDischargingChanged: evaluate()
  Connections { target: root.bat; function onReadyChanged(): void { root.evaluate() } }
  Component.onCompleted: evaluate()
}
