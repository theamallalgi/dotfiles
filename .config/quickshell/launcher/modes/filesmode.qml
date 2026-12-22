import QtQuick
import Quickshell
import Quickshell.Io

// "/" searches files, "//" searches folders (foldersOnly)
Mode {
  id: self

  property bool foldersOnly: false
  readonly property string home: Quickshell.env("HOME")

  pattern: foldersOnly ? /^\/\// : /^\//
  label: foldersOnly ? "folders" : "files"
  results: active ? build() : []

  property var found: []
  property var recent: []
  property bool dirty: false
  property bool recentLoaded: false

  function build(): var {
    const list = term === "" ? (foldersOnly ? [] : recent) : found
    return list.map(p => entry(p))
  }

  function entry(p: string): var {
    const q = p.replace(/\/+$/, "")
    const k = q.lastIndexOf("/")
    let dir = k > 0 ? q.slice(0, k) : "/"
    if (dir.startsWith(home)) dir = "~" + dir.slice(home.length)
    return { label: q.slice(k + 1), sub: dir, value: q }
  }

  function search(): void {
    // one fd at a time; if a newer query arrives mid-run, rerun when it ends
    if (fd.running) { dirty = true; return }
    dirty = false
    fd.command = ["fd", "--type", foldersOnly ? "d" : "f", "--absolute-path",
      "--fixed-strings", "--ignore-case", "--max-results", "50", "--", term, home]
    fd.running = true
  }

  onActiveChanged: {
    if (!active) return
    found = []
    if (!foldersOnly && !recentLoaded) { recentLoaded = true; recentProc.running = true }
    if (term !== "") timer.restart()
  }

  onTermChanged: if (active) timer.restart()
  onReset: { found = []; recentLoaded = false }
  onSelected: item => {
    Quickshell.execDetached(["xdg-open", item.value])
    done()
  }

  Timer {
    id: timer
    interval: 120
    onTriggered: if (self.active && self.term !== "") self.search()
  }

  Process {
    id: fd
    stdout: StdioCollector {
      onStreamFinished: self.found = text.split("\n")
        .filter(l => l !== "")
        .sort((a, b) => a.length - b.length)
    }
    onRunningChanged: if (!running && self.dirty) self.search()
  }

  readonly property string recentScript: `grep -o 'href="file://[^"]*"' "$HOME/.local/share/recently-used.xbel" 2>/dev/null | tac | sed -e 's|^href="file://||' -e 's|"$||' -e 's|&amp;|\\&|g' -e 's|%|\\\\x|g' | while IFS= read -r p; do p=$(printf '%b' "$p"); [ -f "$p" ] && echo "$p"; done | head -30`

  Process {
    id: recentProc
    command: ["bash", "-c", self.recentScript]
    stdout: StdioCollector {
      onStreamFinished: self.recent = text.split("\n").filter(l => l !== "")
    }
  }
}
