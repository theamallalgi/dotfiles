import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick.Effects
import ".."
import "../fx"
import "modes"

PanelWindow {
  id: root
  visible: openFx.shown
  property alias open: openFx.open
  anchors { top: true }
  margins { top: 300 - root.shadowPad }
  implicitWidth: panelW + shadowPad * 2
  implicitHeight: inputBox.height + 5 + maxLines * rowH + 6 + shadowPad * 2
  mask: Region { item: panel }
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

  readonly property color bgMain: "#051177"
  readonly property color bgAlt: "#040F6E"
  readonly property color edge: "#1327a8"
  readonly property color dim: "#c0c9c3"
  readonly property color sel: "#ffffff"
  readonly property color selBg: "#030c5b"
  readonly property color selBr: "#011033"
  readonly property int rowH: 36
  readonly property int panelW: 400
  readonly property int shadowPad: 100   // room around the panel for the shadow; keep it >= blurMax + offset
  readonly property int maxLines: 10
  readonly property string fontFamily: "Berkeley Mono"
  readonly property int fontSize: 13

  // ---------- modes ----------
  AppsMode { id: appsMode }
  FilesMode { id: filesMode }
  FilesMode { id: foldersMode; foldersOnly: true }
  CalcMode { id: calcMode }
  ClipMode { id: clipMode }
  KillMode { id: killMode }
  TvMode { id: tvMode }
  CmdMode { id: cmdMode }

  // order matters: more specific prefixes first (":tv" before ":", "//" before "/")
  readonly property var modes: [tvMode, killMode, cmdMode, foldersMode, filesMode, calcMode, clipMode]

  property string query: ""
  property var current: appsMode
  readonly property var results: current.results

  function route(q: string): void {
    let next = appsMode
    for (const m of modes) {
      if (m.claims(q)) { next = m; break }
    }
    if (next !== current) {
      current.active = false
      current = next
    }
    next.query = q
    next.active = true
  }

  function launch(i: int, force: bool): void {
    if (i < 0 || i >= results.length) return
    current.selected(results[i], force)
  }

  // Esc and Backspace on an empty term step back one level, or close
  function back(): void {
    if (current.canBack) current.stepBack()
    else open = false
  }

  function setInput(t: string): void {
    input.text = t
    input.cursorPosition = t.length
  }

  Component.onCompleted: {
    for (const m of [appsMode, ...modes]) {
      m.fill.connect(setInput)
      m.done.connect(() => { root.open = false })
    }
    route("")
  }

  onQueryChanged: route(query)

  IpcHandler {
    target: "launcher"
    function toggle(): void { root.open = !root.open }
  }

  onOpenChanged: {
    if (!open) return
    input.text = ""
    for (const m of [appsMode, ...modes]) m.reset()
    list.currentIndex = 0
    Qt.callLater(() => input.forceActiveFocus())
  }

  // ---------- shadow ----------
  // Black copy of the panel's shape, blurred by MultiEffect into a soft shadow.
  // It sits behind the panel and is NOT part of the OpenFx animation (that keeps
  // the open/close effect identical to before).
  Rectangle {
    id: caster
    x: root.shadowPad; y: root.shadowPad
    width: panel.width; height: panel.height
    color: "black"
    visible: false
  }
  MultiEffect {
    id: shadow
    source: caster
    anchors.fill: caster
    autoPaddingEnabled: true
    blurMax: 64                  // blur radius at shadowBlur 1.0 (Qt caps it at 64)
    shadowEnabled: true
    shadowColor: "black"
    shadowOpacity: 0.85
    shadowBlur: 1.0
    shadowScale: 1.0             // above 1 makes the shadow a bit larger than the panel
    shadowHorizontalOffset: 0
    shadowVerticalOffset: 24

    // hidden while OpenFx plays (its black source would show under the fading
    // panel), fades in once the panel has settled, fades out fast on close
    opacity: root.open && !openFx.active ? 1 : 0
    Behavior on opacity {
      NumberAnimation { duration: root.open ? 140 : 60; easing.type: Easing.OutCubic }
    }
  }

  // ---------- ui ----------
  Item {
    id: panel
    x: root.shadowPad; y: root.shadowPad
    width: root.panelW
    height: col.implicitHeight

    Rectangle {
      anchors.fill: parent
      color: root.bgMain
    }

    Column {
      id: col
      width: parent.width
      spacing: 5

      // inputbar
      Rectangle {
        id: inputBox
        width: parent.width
        implicitHeight: input.implicitHeight + 26
        color: root.bgAlt
        border { width: 3; color: root.edge }

        TextInput {
          id: input
          anchors {
            left: parent.left; right: modeTag.left; verticalCenter: parent.verticalCenter
            leftMargin: 15; rightMargin: modeTag.text === "" ? 0 : 10
          }
          color: "#c0c9c3"
          font { family: root.fontFamily; pointSize: root.fontSize; bold: true }

          FontMetrics { id: fm; font: input.font }

          cursorDelegate: Rectangle {
            width: fm.advanceWidth("M")
            color: root.sel
            opacity: 0.55
          }

          onTextChanged: { root.query = text; list.currentIndex = 0 }
          Keys.onEscapePressed: root.back()
          Keys.onReturnPressed: e => root.launch(list.currentIndex, !!(e.modifiers & Qt.ShiftModifier))
          Keys.onDownPressed: list.incrementCurrentIndex()
          Keys.onUpPressed: list.decrementCurrentIndex()
          Keys.onPressed: e => {
            if (e.key === Qt.Key_Backspace && root.current.canBack && root.current.term === "") {
              root.back()
              e.accepted = true
              return
            }
            if (e.modifiers & Qt.ControlModifier) {
              if (e.key === Qt.Key_J) { list.incrementCurrentIndex(); e.accepted = true }
              if (e.key === Qt.Key_K) { list.decrementCurrentIndex(); e.accepted = true }
            }
          }
        }

        Text {
          anchors.fill: input
          visible: input.text === ""
          text: ""
          color: root.edge
          font: input.font
        }

        // active mode label; in tv stage 2 it shows the series name
        Text {
          id: modeTag
          anchors { right: parent.right; rightMargin: 15; verticalCenter: parent.verticalCenter }
          width: Math.min(implicitWidth, inputBox.width * 0.4)
          elide: Text.ElideRight
          text: root.current.label
          color: root.dim
          font { family: root.fontFamily; pointSize: root.fontSize - 3 }
        }
      }

      // listview
      Rectangle {
        width: parent.width
        visible: height > 1
        height: root.results.length > 0 ? Math.min(root.results.length, root.maxLines) * root.rowH + 6 : 0
        color: root.bgMain
        border { width: 3; color: root.edge }

        Behavior on height {
          NumberAnimation { duration: 90; easing.type: Easing.OutCubic }
        }

        ListView {
          id: list
          anchors { fill: parent; margins: 3 }
          model: root.results
          clip: true
          interactive: false
          highlightMoveDuration: 0
          onModelChanged: currentIndex = 0

          delegate: Rectangle {
            id: row
            required property var modelData
            required property int index
            readonly property bool current: ListView.isCurrentItem

            width: list.width
            height: root.rowH
            color: current ? root.selBg : (index % 2 === 1 ? root.bgAlt : root.bgMain)

            // selected border: 16px left, 3px top and bottom (top and bottom are set to height 0 = off)
            Rectangle { visible: row.current; width: 16; height: parent.height; color: root.selBr }
            Rectangle { visible: row.current; width: parent.width; height: 0; color: root.selBg }
            Rectangle { visible: row.current; width: parent.width; height: 0; y: parent.height - 3; color: root.selBg }

            // right side: folder path, pid, hint
            Text {
              id: subText
              anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
              width: Math.min(implicitWidth, row.width * 0.45)
              text: row.modelData.sub
              elide: Text.ElideLeft
              color: row.current ? root.sel : root.dim
              opacity: 0.7
              font { family: root.fontFamily; pointSize: root.fontSize - 3 }
            }

            Text {
              anchors { left: parent.left; leftMargin: 28; right: subText.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
              text: row.modelData.label
              elide: Text.ElideRight
              color: row.current ? root.sel : root.dim
              font { family: root.fontFamily; pointSize: root.fontSize; bold: true }
            }

            MouseArea {
              anchors.fill: parent
              onClicked: root.launch(row.index, false)
              hoverEnabled: true
              onPositionChanged: list.currentIndex = row.index
              cursorShape: Qt.PointingHandCursor
            }
          }
        }
      }
    }
  }

  OpenFx { id: openFx; target: panel; origin: Item.Top; duration: 150 }
}
