import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import ".."
import "../fx"

PanelWindow {
  id: root
  visible: openFx.shown
  anchors { bottom: true; left: true; right: false }
  margins { bottom: 8; left: 8 }
  implicitWidth: panel.width
  implicitHeight: panel.height
  mask: Region { item: panel }
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

  // ---------- colors: edit here ----------
  // panel (normal)
  readonly property color panelTop: "#000024"
  readonly property color panelBottom: "#001C5B"
  readonly property color panelBorder: panelBottom
  readonly property color panelFg: "#abb2bf"

  // muted (error)
  readonly property color badTop: "#550000"
  readonly property color badBottom: "#710202"
  readonly property color badBorder: badBottom
  readonly property color badFg: "#ff4a4a"

  // motion
  readonly property int animMs: 90

  // change to match `ls /sys/class/backlight`
  readonly property string backlightPath: "/sys/class/backlight/intel_backlight"

  readonly property PwNode sink: Pipewire.defaultAudioSink
  readonly property real volume: sink?.audio?.volume ?? 0
  readonly property bool muted: sink?.audio?.muted ?? false
  readonly property int percent: Math.round(volume * 100)

  readonly property real maxBrightness: Math.max(1, Number(maxFile.text()))
  readonly property real brightness: Number(curFile.text()) / maxBrightness
  readonly property int brightnessPercent: Math.round(brightness * 100)

  // which value the panel is currently showing
  property string kind: "volume"
  readonly property bool showMuted: kind === "volume" && muted

  // ignore the values pipewire and sysfs report while the shell starts
  property bool ready: false

  function show(newKind: string): void {
    if (!ready) return
    kind = newKind
    openFx.open = true
    hideTimer.restart()
  }

  PwObjectTracker { objects: [root.sink] }

  Connections {
    target: root.sink?.audio ?? null
    function onVolumeChanged(): void { root.show("volume") }
    function onMutedChanged(): void { root.show("volume") }
  }

  FileView {
    id: maxFile
    path: root.backlightPath + "/max_brightness"
    blockLoading: true
  }

  FileView {
    id: curFile
    path: root.backlightPath + "/actual_brightness"
    watchChanges: true
    onFileChanged: reload()
    onLoaded: root.show("brightness")
  }

  Timer { interval: 1000; running: true; onTriggered: root.ready = true }
  Timer { id: hideTimer; interval: 1500; onTriggered: openFx.open = false }

  Rectangle {
    id: panel
    width: 115
    height: 40
    anchors.horizontalCenter: parent.horizontalCenter
    // a gradient ignores `color`, so the fade lives on each stop
    gradient: Gradient {
      GradientStop {
        position: 0.0
        color: root.showMuted ? root.badTop : root.panelTop
        Behavior on color { ColorAnimation { duration: root.animMs } }
      }
      GradientStop {
        position: 1.0
        color: root.showMuted ? root.badBottom : root.panelBottom
        Behavior on color { ColorAnimation { duration: root.animMs } }
      }
    }
    border {
      width: 3
      color: root.showMuted ? root.badBorder : root.panelBorder
    }

    Behavior on border.color { ColorAnimation { duration: root.animMs } }

    Text {
      id: label
      anchors.centerIn: parent
      text: root.kind === "brightness"
        ? "BRT: " + root.brightnessPercent + "%"
        : root.muted ? "V: MUTED" : "VOL: " + root.percent + "%"
      color: root.showMuted ? root.badFg : root.panelFg
      font { family: Theme.font; pointSize: 12; bold: true }

      Behavior on color { ColorAnimation { duration: root.animMs } }
    }
  }

  OpenFx { id: openFx; target: panel; origin: Item.TopLeft; duration: 150 }
}
