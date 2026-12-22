import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import Quickshell.Services.Notifications
import ".."
import "../notifications"
import "../fx"
import "../todo"

PanelWindow {
  id: root
  visible: openFx.shown
  property alias open: openFx.open
  // The window is full height and never resizes. Only the panel inside it animates.
  // anchors { top: true; right: true; bottom: true }
  margins { top: root.marginTop; right: root.marginRight }
  implicitWidth: root.panelW
  // full height only when the notification list needs room to animate
  anchors { top: true; right: true; bottom: root.showRecentNotifications }
  implicitHeight: panel.height   // ignored while top and bottom are both anchored
  // clicks pass through everything below the panel
  mask: Region { item: panel }
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay

  // FOCUS FIX: brief Exclusive prime on open so the menu gets the keyboard,
  // then OnDemand so click-outside still works through the focus grab.
  property bool prime: false
  WlrLayershell.keyboardFocus: !open ? WlrKeyboardFocus.None
    : prime ? WlrKeyboardFocus.Exclusive
    : WlrKeyboardFocus.OnDemand

  // ---------- options ----------
  readonly property bool showRecentNotifications: false   // false = no notifications section

  // ---------- colors: edit here ----------
  // panel
  readonly property color panelTop: "#000024"        // base bg
  readonly property color panelBottom: "#001C5B"
  readonly property color panelBorder: panelBottom

  // button: idle
  readonly property color btnBg: "#00003D"
  readonly property color btnFg: "#abb2bf"
  readonly property color btnBorder: btnBg
  // button: hover / focus
  readonly property color btnBgHover: "#00005B"
  readonly property color btnFgHover: "#ffffff"
  readonly property color btnBorderHover: btnBgHover

  // active (green): idle
  readonly property color okTop: "#004d20"
  readonly property color okBottom: "#081f19"
  readonly property color okFg: "#47cd8e"
  readonly property color okBorder: okBottom
  // active (green): hover / focus
  readonly property color okTopHover: "#146b38"
  readonly property color okBottomHover: "#081f19"
  readonly property color okFgHover: "#5CD797"
  readonly property color okBorderHover: okBottomHover

  // warning (orange, "Disconnected" etc.): idle
  readonly property color warnTop: "#1f0f0b"
  readonly property color warnBottom: "#331b17"
  readonly property color warnFg: "#e09066"
  readonly property color warnBorder: warnBottom
  // warning: hover / focus
  readonly property color warnTopHover: "#1f0f0b"
  readonly property color warnBottomHover: "#492621"
  readonly property color warnFgHover: "#e49971"
  readonly property color warnBorderHover: warnBottomHover

  // error (red): idle
  readonly property color badTop: "#550000"
  readonly property color badBottom: "#710202"
  readonly property color badFg: "#ff4a4a"
  readonly property color badBorder: badBottom
  // error: hover / focus
  readonly property color badTopHover: "#550000"
  readonly property color badBottomHover: "#850909"
  readonly property color badFgHover: "#ff7777"
  readonly property color badBorderHover: badBottomHover

  // clear all button: idle
  readonly property color clearBg: "#00003D"
  readonly property color clearFg: "#abb2bf"
  readonly property color clearBorder: clearBg
  // clear all button: hover / focus
  readonly property color clearBgHover: "#00005B"
  readonly property color clearFgHover: "#ffffff"
  readonly property color clearBorderHover: clearBgHover

  // text
  readonly property color titleFg: "#767eb8"         // section titles
  readonly property color descFg: "#4C5593"          // "no notifications"

  // notification cards: normal
  readonly property color cardTop: "#00003D"
  readonly property color cardBottom: "#000037"
  readonly property color cardBorder: cardBottom
  readonly property color cardFg: "#abb2bf"
  readonly property color cardStripe: cardTop

  // notification cards: critical
  readonly property color critTop: "#550000"
  readonly property color critBottom: "#4F0000"
  readonly property color critBorder: critBottom
  readonly property color critFg: "#ff4a4a"
  readonly property color critStripe: "#5B0000"

  readonly property color scrollBar: "#4C5593"

  // tone table: maps a tone NAME to its colors.
  // The ({ ... }) parentheses matter: without them QML reads the braces as a
  // code block instead of an object literal.
  //   top / bottom / fg / border     = idle
  //   topF / bottomF / fgF / borderF = hovered or keyboard-focused
  readonly property var tones: ({
    normal: { top: btnBg,   bottom: btnBg,      fg: btnFg,   border: btnBorder,
              topF: btnBgHover,   bottomF: btnBgHover,    fgF: btnFgHover,   borderF: btnBorderHover },
    ok:     { top: okTop,   bottom: okBottom,   fg: okFg,    border: okBorder,
              topF: okTopHover,   bottomF: okBottomHover,   fgF: okFgHover,   borderF: okBorderHover },
    warn:   { top: warnTop, bottom: warnBottom, fg: warnFg,  border: warnBorder,
              topF: warnTopHover, bottomF: warnBottomHover, fgF: warnFgHover, borderF: warnBorderHover },
    bad:    { top: badTop,  bottom: badBottom,  fg: badFg,   border: badBorder,
              topF: badTopHover,  bottomF: badBottomHover,  fgF: badFgHover,  borderF: badBorderHover },
    clear:  { top: clearBg, bottom: clearBg,    fg: clearFg, border: clearBorder,
              topF: clearBgHover, bottomF: clearBgHover,    fgF: clearFgHover, borderF: clearBorderHover }
  })

  // layout
  readonly property int panelW: 420
  readonly property int marginTop: 36
  readonly property int marginRight: 9
  readonly property int pad: 16
  readonly property int gap: 6
  readonly property int sectionGap: 32
  readonly property int headGap: 10
  readonly property int btnH: 34
  readonly property int btnPad: 6
  readonly property int tilePad: 8     // notification cards
  readonly property int tileInset: 10   // square tiles
  readonly property int lineGap: 2
  readonly property int panelBw: TodoStyle.panelBorderW
  readonly property int btnBw: 1
  readonly property int barW: 4
  readonly property int clearW: 100
  readonly property int powerCols: 3
  readonly property int tileCols: 3
  readonly property int tileRows: 2
  readonly property int tileCount: tileCols * tileRows
  readonly property int padBottomExtra: 16
  readonly property int notifMaxH: 200   // notification list scrolls past this height

  // type
  readonly property int textPt: 11
  readonly property int headPt: 11
  readonly property int tilePt: 10
  readonly property int iconPt: 20

  // motion: all timings live here, like every other number in this file.
  // Rule of thumb: under ~100ms feels instant, 100-150ms feels smooth but
  // quick, over 250ms starts to feel slow for UI that reacts to the cursor.
  // Set animMs and pressMs to 0 to turn the color and press animations off.
  // The open/close animation is OpenFx: set its `duration` to 0 to disable it.
  readonly property int animMs: TodoStyle.hoverMs      // hover/focus color fades
  readonly property int pressMs: 70      // press squish (shorter = snappier)
  readonly property int collapseMs: 90   // notification list resize, same as the launcher list

  // behavior
  readonly property int closeGuardMs: 300
  readonly property int primeMs: 100     // FOCUS FIX: how long the Exclusive prime lasts
  readonly property string sambaUnit: "smb"
  readonly property string warmBin: "hyprsunset"   // warm light = this program running
  readonly property int warmTemp: 4000             // kelvin, lower = warmer
  // readonly property var wifiCmd: ["networkmanager_dmenu"]
  readonly property var wifiCmd: ["qs", "ipc", "call", "wifimenu", "toggle"]
  // readonly property var btCmd: ["bzmenu", "-l", "rofi"]
  readonly property var btCmd: ["qs", "ipc", "call", "btmenu", "toggle"]
  readonly property var powerItems: [
    { label: "SHUTDOWN", cmd: ["systemctl", "poweroff"] },
    { label: "REBOOT",   cmd: ["systemctl", "reboot"] },
    { label: "LOG OUT",  cmd: ["bash", "-c", "loginctl terminate-user $USER"] },
    { label: "SLEEP",    cmd: ["systemctl", "suspend"] },
    { label: "LOCK",     cmd: ["hyprlock"] },
    { label: "BIOS",     cmd: ["systemctl", "reboot", "--firmware-setup"] }
  ]
  // PowerProfiles is a singleton from Quickshell.Services.UPower.
  // It talks to power-profiles-daemon, so that daemon must be running.
  readonly property var profileItems: [
    { label: "POWER SAVER",  profile: PowerProfile.PowerSaver },
    { label: "BALANCED",     profile: PowerProfile.Balanced },
    { label: "PERFORMANCE",  profile: PowerProfile.Performance }
  ]

  // keyboard focus indices: one flat number line through every focusable item.
  // power: 0..4, tiles: 5..10 (two rows of 3), profile segments: 11..13, clear button: 14
  // tile order is the Grid order: wifi, bt, tailscale / warm light, samba, dnd
  readonly property int powerCount: powerItems.length
  readonly property int profileCount: profileItems.length
  readonly property int wifiIdx: powerCount
  readonly property int btIdx: powerCount + 1
  readonly property int tailIdx: powerCount + 2
  readonly property int warmIdx: powerCount + 3
  readonly property int sambaIdx: powerCount + 4
  readonly property int dndIdx: powerCount + 5
  readonly property int profileIdx: powerCount + tileCount
  readonly property int clearIdx: profileIdx + profileCount
  readonly property int count: clearIdx + (showRecentNotifications && Store.history.length > 0 ? 1 : 0)
  property int cur: 0

  // raw state: plain strings straight from the commands.
  property string wifiRadio: ""     // "enabled" | "disabled" | "error" | "" (not checked yet)
  property string sambaState: ""    // output of `systemctl is-active`
  property string tailState: ""     // tailscale BackendState, or "missing" | "error"
  property string warmState: ""     // "on" | "off" | "missing"
  property string conn: ""
  property double closedAt: 0

  readonly property bool sambaOn: sambaState === "active"
  readonly property bool tailOn: tailState === "Running"
  readonly property bool warmOn: warmState === "on"

  // view models: each is { tone, text }, which is all a Tile needs.
  readonly property var wifiView: {
    if (wifiRadio === "") return { tone: "normal", text: "..." }
    if (wifiRadio === "disabled") return { tone: "normal", text: "OFF" }
    if (wifiRadio !== "enabled") return { tone: "bad", text: "Error" }
    return conn !== ""
      ? { tone: "ok", text: conn }
      : { tone: "warn", text: "Disconnected" }
  }

  readonly property var btView: {
    const a = Bluetooth.defaultAdapter
    if (!a) return { tone: "bad", text: "Unavailable" }
    if (!a.enabled) return { tone: "normal", text: "OFF" }
    const dev = a.devices.values.find(x => x.connected)
    return dev
      ? { tone: "ok", text: dev.name }
      : { tone: "warn", text: "Disconnected" }
  }

  readonly property var sambaStates: ({
    "":           { tone: "normal", text: "..." },
    active:       { tone: "ok",     text: "ON" },
    inactive:     { tone: "normal", text: "OFF" },
    activating:   { tone: "warn",   text: "Starting" },
    deactivating: { tone: "warn",   text: "Stopping" },
    failed:       { tone: "bad",    text: "Failed" }
  })
  readonly property var sambaView: sambaStates[sambaState] ?? { tone: "bad", text: "Missing" }

  readonly property var tailStates: ({
    "":               { tone: "normal", text: "..." },
    NoState:          { tone: "normal", text: "..." },
    Running:          { tone: "ok",     text: "ON" },
    Stopped:          { tone: "normal", text: "OFF" },
    Starting:         { tone: "warn",   text: "Starting" },
    NeedsLogin:       { tone: "warn",   text: "Login" },
    NeedsMachineAuth: { tone: "warn",   text: "Approve" },
    missing:          { tone: "bad",    text: "Missing" },
    error:            { tone: "bad",    text: "Unavailable" }
  })
  readonly property var tailView: tailStates[tailState] ?? { tone: "bad", text: "Unknown" }

  readonly property var warmStates: ({
    "":      { tone: "normal", text: "..." },
    on:      { tone: "ok",     text: "ON" },
    off:     { tone: "normal", text: "OFF" },
    missing: { tone: "bad",    text: "Missing" }
  })
  readonly property var warmView: warmStates[warmState] ?? { tone: "bad", text: "Unknown" }

  // dnd lives in Store (it has to, the popups read it), so this just mirrors it
  readonly property var dndView: Store.dnd
    ? { tone: "ok", text: "ON" }
    : { tone: "normal", text: "OFF" }

  function run(cmd: var): void {
    Quickshell.execDetached(cmd)
    open = false
  }

  function refresh(): void {
    sambaCheck.running = true
    wifiCheck.running = true
    connCheck.running = true
    tailCheck.running = true
    warmCheck.running = true
  }

  function setSamba(on: bool): void {
    sambaSet.command = ["systemctl", on ? "start" : "stop", sambaUnit]
    sambaSet.running = true
  }

  // the daemon is not enabled at boot, so the toggle starts and stops it too.
  // `tailscale up` is capped: when logged out it would wait forever.
  function setTailscale(on: bool): void {
    if (tailSet.running) return
    if (on) tailState = "Starting"
    tailSet.command = ["bash", "-c", on
      ? "systemctl start tailscaled && tailscale up --timeout=10s"
      : "tailscale down; systemctl stop tailscaled"]
    tailSet.running = true
  }

  // hyprsunset keeps running while the warm light is on, so start it detached
  // (it must outlive this shell) and stop it by name.
  function setWarm(on: bool): void {
    Quickshell.execDetached(on ? [warmBin, "-t", String(warmTemp)] : ["pkill", "-x", warmBin])
    warmRecheck.restart()
  }

  function clearAll(): void {
    Store.clear()
    cur = Math.min(cur, count - 1)
  }

  function setProfile(p: var): void {
    if (p === PowerProfile.Performance && !PowerProfiles.hasPerformanceProfile) return
    PowerProfiles.profile = p
  }

  function activate(i: int): void {
    if (i < powerCount) run(powerItems[i].cmd)
    else if (i === wifiIdx) run(wifiCmd)
    else if (i === btIdx) run(btCmd)
    else if (i === tailIdx) setTailscale(!tailOn)
    else if (i === warmIdx) setWarm(!warmOn)
    else if (i === sambaIdx) setSamba(!sambaOn)
    else if (i === dndIdx) Store.dnd = !Store.dnd
    else if (i >= profileIdx && i < clearIdx) setProfile(profileItems[i - profileIdx].profile)
    else if (i === clearIdx) clearAll()
  }

  function move(dx: int, dy: int): void {
    let i = cur
    const lastRowStart = Math.floor((powerCount - 1) / powerCols) * powerCols

    if (dx !== 0) {
      i += dx
    } else if (dy > 0) {
      if (i < powerCount)
        i = i + powerCols < powerCount ? i + powerCols : wifiIdx + (i % powerCols)
      else if (i < wifiIdx + tileCols)
        i += tileCols                                   // tile row 1 -> row 2
      else if (i < profileIdx)
        i = profileIdx + (i - wifiIdx - tileCols)       // tile row 2 -> profile bar
      else if (i < clearIdx && count > clearIdx)
        i = clearIdx
    } else if (dy < 0) {
      if (i === clearIdx) i = profileIdx + 1
      else if (i >= profileIdx) i = wifiIdx + tileCols + (i - profileIdx)   // profile bar -> tile row 2
      else if (i >= wifiIdx + tileCols) i -= tileCols                       // tile row 2 -> row 1
      else if (i >= wifiIdx) i = Math.min(powerCount - 1, lastRowStart + (i - wifiIdx))
      else i -= powerCols
    }
    cur = Math.max(0, Math.min(count - 1, i))
  }

  onOpenChanged: {
    if (!open) { closedAt = Date.now(); return }
    cur = 0
    refresh()
  }
  onVisibleChanged: if (visible) Qt.callLater(() => keys.forceActiveFocus())

  // FOCUS FIX: separate handler so onOpenChanged above stays untouched
  Connections {
    target: root
    function onOpenChanged(): void {
      root.prime = root.open
      if (root.open) primeTimer.restart()
      else primeTimer.stop()
    }
  }
  Timer { id: primeTimer; interval: root.primeMs; onTriggered: root.prime = false }

  // Fade: our own animation type, a ColorAnimation with our timing baked in.
  // Behaviors below use it, so changing the feel of every color fade is a
  // one-line edit here. `component X: Y` makes a reusable copy of Y with
  // your settings, the same trick as Box, Tile and Head.
  // OutCubic = starts fast and settles gently, which feels natural for UI.
  component Fade: ColorAnimation {
    duration: root.animMs
    easing.type: Easing.OutCubic
  }
  component Collapse: NumberAnimation {
    duration: root.collapseMs
    easing.type: Easing.OutCubic
  }

  IpcHandler {
    target: "controlcenter"
    function toggle(): void {
      if (!root.open && Date.now() - root.closedAt < root.closeGuardMs) return
      root.open = !root.open
    }
  }

  // FOCUS FIX: grab waits for the prime to end so the two never overlap
  HyprlandFocusGrab {
    windows: [root]
    active: root.open && root.visible && !root.prime
    onCleared: root.open = false
  }

  Process {
    id: sambaCheck
    command: ["systemctl", "is-active", root.sambaUnit]
    stdout: StdioCollector { onStreamFinished: root.sambaState = text.trim() }
  }
  Process { id: sambaSet; onExited: sambaCheck.running = true }

  // tailscale: prints "missing" if the binary is not installed, otherwise the JSON
  // status. An empty or broken reply (daemon not running) becomes "error".
  Process {
    id: tailCheck
    command: ["bash", "-c", "command -v tailscale >/dev/null || { echo missing; exit 0; }; systemctl is-active -q tailscaled || { echo stopped; exit 0; }; tailscale status --json 2>/dev/null"]
    stdout: StdioCollector {
      onStreamFinished: {
        const t = text.trim()
        if (t === "missing") { root.tailState = "missing"; return }
        if (t === "stopped") { root.tailState = "Stopped"; return }
        try { root.tailState = JSON.parse(t).BackendState ?? "error" }
        catch (e) { root.tailState = "error" }
      }
    }
  }
  Process { id: tailSet; onExited: tailCheck.running = true }

  // warm light: running program = on. The binary name is passed as $1, not pasted in.
  Process {
    id: warmCheck
    command: ["bash", "-c", "pgrep -x \"$1\" >/dev/null && echo on || { command -v \"$1\" >/dev/null && echo off || echo missing; }", "_", root.warmBin]
    stdout: StdioCollector { onStreamFinished: root.warmState = text.trim() }
  }
  // the toggle starts or kills a process without waiting, so look again shortly after
  Timer { id: warmRecheck; interval: 300; onTriggered: warmCheck.running = true }

  Process {
    id: wifiCheck
    command: ["nmcli", "radio", "wifi"]
    stdout: StdioCollector {
      onStreamFinished: if (text.trim() !== "") root.wifiRadio = text.trim()
    }
    onExited: code => { if (code !== 0) root.wifiRadio = "error" }
  }
  Process {
    id: connCheck
    command: ["nmcli", "-g", "GENERAL.CONNECTION", "dev", "show", "wlan0"]
    stdout: StdioCollector {
      onStreamFinished: root.conn = text.trim() === "--" ? "" : text.trim()
    }
  }

  // Box: a focusable, clickable rectangle with a top-to-bottom gradient and a border.
  // Flat tones simply use the same color for both stops.
  component Box: Rectangle {
    id: box
    property string label: ""
    property int idx: -1
    property string tone: "normal"
    // how far the box shrinks while pressed (1 = no squish). Segments that
    // touch each other, like the profile bar, set this to 1 so no gap opens.
    property real pressScale: 0.97
    readonly property bool focused: idx >= 0 && root.cur === idx

    readonly property var pal: root.tones[tone]
    readonly property color fg: focused ? pal.fgF : pal.fg
    signal clicked

    implicitHeight: root.btnH
    border.width: root.btnBw
    border.color: focused ? pal.borderF : pal.border
    Behavior on border.color { Fade {} }

    gradient: Gradient {
      GradientStop { position: 0.0; color: box.focused ? box.pal.topF : box.pal.top; Behavior on color { Fade {} } }
      GradientStop { position: 1.0; color: box.focused ? box.pal.bottomF : box.pal.bottom; Behavior on color { Fade {} } }
    }

    // press squish: scale shrinks a hair while the mouse button is down.
    // scale grows/shrinks around the item's center by default.
    scale: area.pressed ? pressScale : 1
    Behavior on scale { NumberAnimation { duration: root.pressMs; easing.type: Easing.OutCubic } }

    Text {
      visible: box.label !== ""
      anchors { fill: parent; leftMargin: root.btnPad; rightMargin: root.btnPad }
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
      text: box.label
      elide: Text.ElideRight
      color: box.fg
      // box.fg is readonly, and Behaviors cannot attach to read-only
      // properties. So the Behavior goes on this Text's own `color`, which
      // is writable and just happens to be bound to box.fg.
      Behavior on color { Fade {} }
      font { family: Theme.font; pointSize: root.textPt; bold: true }
    }
    MouseArea {
      id: area
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: box.clicked()
      // hovering moves the keyboard cursor, so mouse and keys always agree
      onContainsMouseChanged: if (containsMouse && box.idx >= 0) root.cur = box.idx
    }
  }

  // Tile: a square Box with an icon top-left and title + status bottom-left.
  // `component Tile: Box` means "everything Box has, plus what I add".
  component Tile: Box {
    id: tile
    property string icon: ""
    property string title: ""
    property string status: ""

    height: width   // square: height follows whatever width the Grid gives it
    // Nerd Font glyph. Code points above U+FFFF are written as a surrogate pair.
    // Look up glyphs at nerdfonts.com/cheat-sheet.
    Text {
      anchors { left: parent.left; top: parent.top; margins: root.tileInset }
      text: tile.icon
      color: tile.fg
      Behavior on color { Fade {} }
      font { family: Theme.font; pixelSize: root.iconPt * 1.33 }
    }

    Column {
      anchors { left: parent.left; bottom: parent.bottom; margins: root.tileInset }
      width: parent.width - root.tileInset * 2
      spacing: root.lineGap

      Text {
        width: parent.width
        text: tile.title
        elide: Text.ElideRight
        color: tile.fg
        Behavior on color { Fade {} }
        opacity: 0.7   // dimmer than the status without needing a second color
        font { family: Theme.font; pointSize: root.tilePt; bold: true; capitalization: Font.AllUppercase }
      }
      Text {
        width: parent.width
        text: tile.status
        elide: Text.ElideRight
        color: tile.fg
        Behavior on color { Fade {} }
        font { family: Theme.font; pointSize: root.tilePt; bold: true }
      }
    }
  }

  component Head: Text {
    color: root.titleFg
    font { family: Theme.font; pointSize: root.headPt; bold: true; capitalization: Font.AllUppercase }
  }

  Rectangle {
    id: panel
    width: parent.width
    height: col.implicitHeight + root.pad * 2 + root.padBottomExtra
    radius: TodoStyle.panelRadius
    border { width: root.panelBw; color: root.panelBorder }
    gradient: Gradient {
      GradientStop { position: 0.0; color: root.panelTop }
      GradientStop { position: 1.0; color: root.panelBottom }
    }

    Item {
      id: keys
      focus: true
      Keys.onPressed: e => {
        switch (e.key) {
        case Qt.Key_Escape:
        case Qt.Key_Q:
          root.open = false; break
        case Qt.Key_J: case Qt.Key_Down: case Qt.Key_Tab:
          root.move(0, 1); break
        case Qt.Key_K: case Qt.Key_Up: case Qt.Key_Backtab:
          root.move(0, -1); break
        case Qt.Key_H: case Qt.Key_Left:
          root.move(-1, 0); break
        case Qt.Key_L: case Qt.Key_Right:
          root.move(1, 0); break
        case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space:
          root.activate(root.cur); break
        default:
          return
        }
        e.accepted = true
      }
    }

    Column {
      id: col
      x: root.pad
      y: root.pad
      width: parent.width - root.pad * 2
      spacing: root.sectionGap

      // section 1: power
      Column {
        width: parent.width
        spacing: root.headGap

        Head { text: "Power" }
        Grid {
          width: parent.width
          columns: root.powerCols
          spacing: root.gap
          readonly property real cell: (width - root.gap * (columns - 1)) / columns

          Repeater {
            model: root.powerItems
            Box {
              required property var modelData
              required property int index
              idx: index
              width: parent.cell
              label: modelData.label
              onClicked: root.activate(index)
            }
          }
        }
      }

      // section 2: toggles, six square tiles in two rows of three
      Column {
        width: parent.width
        spacing: root.headGap

        Head { text: "Toggles" }
        Grid {
          width: parent.width
          columns: root.tileCols
          spacing: root.gap
          readonly property real cell: (width - root.gap * (columns - 1)) / columns

          Tile {
            idx: root.wifiIdx
            width: parent.cell
            icon: "\udb81\udda9 "
            title: "Wifi"
            status: root.wifiView.text
            tone: root.wifiView.tone
            onClicked: root.activate(idx)
          }
          Tile {
            idx: root.btIdx
            width: parent.cell
            icon: "\udb80\udcaf"
            title: "Bluetooth"
            status: root.btView.text
            tone: root.btView.tone
            onClicked: root.activate(idx)
          }
          Tile {
            idx: root.tailIdx
            width: parent.cell
            icon: "\udb81\udd82"
            title: "Tailscale"
            status: root.tailView.text
            tone: root.tailView.tone
            onClicked: root.activate(idx)
          }
          Tile {
            idx: root.warmIdx
            width: parent.cell
            icon: "\uf441"
            title: "Warm Light"
            status: root.warmView.text
            tone: root.warmView.tone
            onClicked: root.activate(idx)
          }
          Tile {
            idx: root.sambaIdx
            width: parent.cell
            icon: "\udb83\udd3d"
            title: "Samba"
            status: root.sambaView.text
            tone: root.sambaView.tone
            onClicked: root.activate(idx)
          }
          Tile {
            idx: root.dndIdx
            width: parent.cell
            icon: "\udb82\ude93"
            title: "DND"
            status: root.dndView.text
            tone: root.dndView.tone
            onClicked: root.activate(idx)
          }
        }
      }

      // section 3: power profile, one bar made of three touching segments
      Column {
        width: parent.width
        spacing: root.headGap

        Head { text: "Power Profile" }
        Row {
          width: parent.width
          spacing: 0
          readonly property int cell: Math.floor(width / root.profileItems.length)

          Repeater {
            model: root.profileItems
            Box {
              required property var modelData
              required property int index
              idx: root.profileIdx + index
              label: modelData.label
              width: index === root.profileItems.length - 1
                ? parent.width - parent.cell * index
                : parent.cell
              // no squish here: the segments touch, so shrinking one would
              // briefly open a gap between it and its neighbor.
              pressScale: 1
              // The selected segment changes tone when the daemon's profile
              // changes, and the Behaviors inside Box fade it. So the green
              // slides from one segment to the next instead of snapping.
              tone: PowerProfiles.profile === modelData.profile ? "ok" : "normal"
              onClicked: root.activate(idx)
            }
          }
        }
      }

      // section 4: notifications. A Loader, so nothing inside is created when it is off.
      Loader {
        active: root.showRecentNotifications
        visible: active
        width: parent.width

        sourceComponent: Column {
          spacing: root.headGap

          Item {
            width: parent.width
            height: Store.history.length > 0 ? clearBtn.height : headLabel.implicitHeight
            Behavior on height { Collapse {} }

            Head {
              id: headLabel
              anchors.verticalCenter: parent.verticalCenter
              text: "Recent Notifications"
            }
            Box {
              id: clearBtn
              visible: Store.history.length > 0
              idx: root.clearIdx
              anchors.right: parent.right
              width: root.clearW
              label: "clear all"
              tone: "clear"
              onClicked: root.activate(idx)
            }
          }

          // wrapper: grows with the list up to notifMaxH, then the Flickable scrolls.
          // The indicator lives here, NOT inside the Flickable, because children of
          // a Flickable move with its content.
          Item {
            id: notifBox
            width: parent.width
            height: Math.min(notifCol.implicitHeight, root.notifMaxH)
            Behavior on height { Collapse {} }

            Flickable {
              id: notifScroll
              anchors.fill: parent
              contentWidth: width
              contentHeight: notifCol.implicitHeight
              clip: true
              boundsBehavior: Flickable.StopAtBounds

              Column {
                id: notifCol
                width: notifScroll.width
                spacing: root.gap

                Text {
                  visible: Store.history.length === 0
                  text: "no notifications"
                  color: root.descFg
                  font { family: Theme.font; pointSize: root.textPt; bold: true }
                }

                Repeater {
                  model: Store.history

                  Rectangle {
                    id: card
                    required property var modelData
                    readonly property bool crit: modelData.urgency === NotificationUrgency.Critical
                    width: parent.width
                    height: cardCol.implicitHeight + root.tilePad * 2
                    border { width: root.btnBw; color: card.crit ? root.critBorder : root.cardBorder }
                    gradient: Gradient {
                      GradientStop { position: 0.0; color: card.crit ? root.critTop : root.cardTop }
                      GradientStop { position: 1.0; color: card.crit ? root.critBottom : root.cardBottom }
                    }

                    Rectangle {
                      width: root.barW
                      height: parent.height
                      color: card.crit ? root.critStripe : root.cardStripe
                    }

                    Column {
                      id: cardCol
                      x: root.barW + root.tilePad
                      y: root.tilePad
                      width: parent.width - root.barW - root.tilePad * 2
                      spacing: root.lineGap

                      Text {
                        width: parent.width
                        text: card.modelData.summary
                        elide: Text.ElideRight
                        color: card.crit ? root.critFg : root.cardFg
                        font { family: Theme.font; pointSize: 12; bold: true }
                      }
                      Text {
                        visible: text !== ""
                        width: parent.width
                        text: card.modelData.body
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        color: card.crit ? root.critFg : root.cardFg
                        font { family: Theme.font; pointSize: 10; bold: true }
                      }
                    }
                  }
                }
              }
            }

            // scroll indicator: only when content overflows
            Rectangle {
              visible: notifScroll.contentHeight > root.notifMaxH
              anchors.right: parent.right
              width: 3
              radius: 1
              color: root.scrollBar
              y: notifScroll.visibleArea.yPosition * notifBox.height
              height: notifScroll.visibleArea.heightRatio * notifBox.height
            }
          }
        }
      }
    }
  }

  OpenFx { id: openFx; target: panel; name: "controlcenter"; origin: Item.TopRight }
}
