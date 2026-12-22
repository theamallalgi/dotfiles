import QtQuick
import Quickshell
import ".."

PopupWindow {
  id: root

  // inputs, driven by bar.qml
  property Item clockWindow
  property bool clockHovered: false
  property bool calendarHovered: false

  // state
  property date currentDate: new Date()
  property date todayDate: new Date()
  property bool open: false

  // ---------- colors: edit here ----------
  // panel
  readonly property color panelTop: "#000024"
  readonly property color panelBottom: "#001C5B"
  readonly property color panelBorder: panelBottom

  // button: idle
  readonly property color btnBg: "#00003D"
  readonly property color btnFg: "#abb2bf"
  readonly property color btnBorder: btnBg
  // button: hover
  readonly property color btnBgHover: "#00005B"
  readonly property color btnFgHover: "#ffffff"
  readonly property color btnBorderHover: btnBgHover

  // jump-to-today button (symbol only, same fill as the other buttons)
  readonly property color resetFg: "#abb2bf"
  readonly property color resetFgHover: "#ffffff"

  // today marker (red)
  readonly property color todayTop: "#ff4a4a"
  readonly property color todayBottom: "#ff4a4a"
  readonly property color todayFg: "#550000"

  // text
  readonly property color textFg: "#abb2bf"    // month name, days in this month
  readonly property color titleFg: "#767eb8"   // year, weekday letters
  readonly property color descFg: "#4C5593"    // days outside this month

  // icons
  readonly property string iconToday: "\udb81\udf65"

  // layout
  readonly property int pad: 16
  readonly property int gap: 10
  readonly property int cellW: 36
  readonly property int cellH: 32
  readonly property int btnSize: 30
  readonly property int panelBw: 3
  readonly property int bw: 2
  readonly property int offsetY: 10       // px between clock and popup

  // type
  readonly property int textPt: 11
  readonly property int smallPt: 10

  // motion
  readonly property int openDelayMs: 350  // hover time before opening
  readonly property int closeDelayMs: 220 // grace time before closing
  readonly property int openMs: 220
  readonly property int closeMs: 140
  readonly property int fadeMs: 120
  readonly property int slidePx: 8
  readonly property real startScale: 0.96

  // the 42 days shown, starting on the Sunday of the first week
  readonly property var days: {
    const y = currentDate.getFullYear()
    const m = currentDate.getMonth()
    const first = new Date(y, m, 1)
    const start = 1 - first.getDay()

    return Array.from({ length: 42 }, (_, i) => new Date(y, m, start + i))
  }

  readonly property string todayKey: todayDate.toDateString()

  visible: open || panel.opacity > 0

  implicitWidth: cellW * 7 + (pad + panelBw) * 2
  implicitHeight: col.implicitHeight + (pad + panelBw) * 2

  color: "transparent"

  anchor {
    item: root.clockWindow

    rect.x: root.clockWindow
      ? (root.clockWindow.width - root.width) / 2
      : 0
    rect.y: root.clockWindow
      ? root.clockWindow.height + root.offsetY
      : 0

    edges: Edges.Top | Edges.Left
    gravity: Edges.Bottom | Edges.Right

    adjustment: PopupAdjustment.Slide
  }

  // API used by bar.qml
  function show(): void {
    closeTimer.stop()

    if (!open)
      openTimer.restart()
  }

  function hideLater(): void {
    openTimer.stop()
    closeTimer.restart()
  }

  function shiftMonth(delta: int): void {
    currentDate = new Date(
      currentDate.getFullYear(),
      currentDate.getMonth() + delta,
      1
    )
  }

  function reset(): void {
    todayDate = new Date()
    currentDate = new Date()
  }

  onCurrentDateChanged: gridFade.restart()

  Timer {
    id: openTimer

    interval: root.openDelayMs

    onTriggered: {
      if (root.clockHovered || root.calendarHovered) {
        root.reset()
        root.open = true
      }
    }
  }

  Timer {
    id: closeTimer

    interval: root.closeDelayMs

    onTriggered: {
      if (!root.clockHovered && !root.calendarHovered)
        root.open = false
    }
  }

  // Fade: color animation with our timing baked in
  component Fade: ColorAnimation {
    duration: root.fadeMs
    easing.type: Easing.OutCubic
  }

  // Btn: square button in the same style as the control center boxes
  component Btn: Rectangle {
    id: btn

    property string label: ""
    property int pt: root.textPt
    // text colors can be overridden per button (the today button is red)
    property color fg: root.btnFg
    property color fgHover: root.btnFgHover
    signal clicked

    readonly property bool hot: area.containsMouse

    color: btn.hot ? root.btnBgHover : root.btnBg

    border {
      width: root.bw
      color: btn.hot ? root.btnBorderHover : root.btnBorder
    }

    scale: area.pressed ? 0.94 : 1

    Behavior on color { Fade {} }
    Behavior on border.color { Fade {} }
    Behavior on scale {
      NumberAnimation {
        duration: 70
        easing.type: Easing.OutCubic
      }
    }

    Text {
      anchors.centerIn: parent

      text: btn.label

      color: btn.hot ? btn.fgHover : btn.fg

      Behavior on color { Fade {} }

      font {
        family: Theme.font
        pointSize: btn.pt
        bold: true
      }
    }

    MouseArea {
      id: area

      anchors.fill: parent

      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor

      onClicked: btn.clicked()
    }
  }

  Rectangle {
    id: panel

    width: parent.width
    height: parent.height

    gradient: Gradient {
      GradientStop { position: 0.0; color: root.panelTop }
      GradientStop { position: 1.0; color: root.panelBottom }
    }

    border {
      width: root.panelBw
      color: root.panelBorder
    }

    // open / close motion: fade, rise and a slight scale from the top
    opacity: root.open ? 1 : 0
    scale: root.open ? 1 : root.startScale
    transformOrigin: Item.Top

    transform: Translate {
      y: root.open ? 0 : -root.slidePx

      Behavior on y {
        NumberAnimation {
          duration: root.open ? root.openMs : root.closeMs
          easing.type: root.open ? Easing.OutQuint : Easing.OutCubic
        }
      }
    }

    Behavior on opacity {
      NumberAnimation {
        duration: root.open ? root.openMs : root.closeMs
        easing.type: Easing.OutCubic
      }
    }

    Behavior on scale {
      NumberAnimation {
        duration: root.open ? root.openMs : root.closeMs
        easing.type: root.open ? Easing.OutQuint : Easing.OutCubic
      }
    }

    // keeps the popup open while the mouse is over it
    HoverHandler {
      onHoveredChanged: {
        root.calendarHovered = hovered

        if (hovered) {
          closeTimer.stop()
          root.open = true
        } else {
          root.hideLater()
        }
      }
    }

    Column {
      id: col

      x: root.pad + root.panelBw
      y: root.pad + root.panelBw
      width: root.cellW * 7

      spacing: root.gap

      // header: month, year and navigation (previous, today, next)
      Item {
        width: parent.width
        height: root.btnSize

        Row {
          anchors.verticalCenter: parent.verticalCenter

          spacing: 6

          Text {
            text: Qt.formatDate(root.currentDate, "MMMM")

            color: root.textFg

            font {
              family: Theme.font
              pointSize: root.textPt
              bold: true
              capitalization: Font.AllUppercase
            }
          }

          Text {
            text: Qt.formatDate(root.currentDate, "yyyy")

            color: root.titleFg

            font {
              family: Theme.font
              pointSize: root.textPt
              bold: true
            }
          }
        }

        Row {
          anchors {
            right: parent.right
            verticalCenter: parent.verticalCenter
          }

          spacing: 4

          Btn {
            width: root.btnSize
            height: root.btnSize

            label: "\udb80\udd41"
            pt: root.textPt + 2

            onClicked: root.shiftMonth(-1)
          }

          // jump back to the current month
          Btn {
            width: root.btnSize
            height: root.btnSize

            label: root.iconToday
            pt: root.textPt + 2
            fg: root.resetFg
            fgHover: root.resetFgHover

            onClicked: root.reset()
          }

          Btn {
            width: root.btnSize
            height: root.btnSize

            label: "\udb80\udd42"
            pt: root.textPt + 2

            onClicked: root.shiftMonth(1)
          }
        }
      }

      // weekday labels
      Row {
        Repeater {
          model: ["S", "M", "T", "W", "T", "F", "S"]

          Text {
            required property string modelData

            width: root.cellW

            horizontalAlignment: Text.AlignHCenter

            text: modelData

            color: root.titleFg

            font {
              family: Theme.font
              pointSize: root.smallPt
              bold: true
            }
          }
        }
      }

      // days
      Grid {
        id: daysGrid

        columns: 7

        NumberAnimation {
          id: gridFade

          target: daysGrid
          property: "opacity"

          from: 0.3
          to: 1

          duration: 160
          easing.type: Easing.OutCubic
        }

        Repeater {
          model: root.days

          Item {
            id: cell

            required property date modelData

            readonly property bool inMonth:
              modelData.getMonth() === root.currentDate.getMonth()

            readonly property bool isToday:
              modelData.toDateString() === root.todayKey

            width: root.cellW
            height: root.cellH

            Rectangle {
              anchors.centerIn: parent

              width: root.cellH - 2
              height: width

              visible: cell.isToday

              gradient: Gradient {
                GradientStop { position: 0.0; color: root.todayTop }
                GradientStop { position: 1.0; color: root.todayBottom }
              }
            }

            Text {
              anchors.centerIn: parent

              text: cell.modelData.getDate()

              color: cell.isToday
                ? root.todayFg
                : cell.inMonth
                  ? root.textFg
                  : root.descFg

              font {
                family: Theme.font
                pointSize: root.textPt
                bold: cell.isToday
              }
            }
          }
        }
      }
    }
  }
}
