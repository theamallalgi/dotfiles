import Quickshell
import Quickshell.Io

Mode {
  id: self

  pattern: /^;/
  label: "clipboard"
  results: active ? build() : []

  property var entries: []

  function build(): var {
    const q = term.toLowerCase()
    return entries
      .filter(c => c.text.toLowerCase().includes(q))
      .slice(0, 50)
      .map(c => ({ label: c.text, sub: "", value: c.id }))
  }

  onActiveChanged: if (active) proc.running = true
  onSelected: item => {
    Quickshell.execDetached(["sh", "-c", 'cliphist decode "$1" | wl-copy', "sh", item.value])
    done()
  }

  Process {
    id: proc
    command: ["cliphist", "list"]
    stdout: StdioCollector {
      onStreamFinished: self.entries = text.split("\n")
        .filter(l => l.includes("\t"))
        .map(l => {
          const k = l.indexOf("\t")
          return { id: l.slice(0, k), text: l.slice(k + 1) }
        })
    }
  }
}
