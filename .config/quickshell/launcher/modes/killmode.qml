import Quickshell
import Quickshell.Io

Mode {
  id: self

  pattern: /^:kill(\s|$)/
  label: "kill"
  results: active ? build() : []

  property var procs: []

  function build(): var {
    const q = term.toLowerCase()
    return procs
      .filter(p => p.name.toLowerCase().includes(q))
      .slice(0, 50)
      .map(p => ({ label: p.name, sub: "pid " + p.pid + "  " + p.mem + "%", value: p.pid }))
  }

  onActiveChanged: if (active) proc.running = true
  onSelected: (item, force) => {
    Quickshell.execDetached(["kill", force ? "-KILL" : "-TERM", item.value])
    done()
  }

  Process {
    id: proc
    command: ["ps", "-U", Quickshell.env("USER"), "-o", "pid=,comm=,%mem=", "--sort=-%mem"]
    stdout: StdioCollector {
      onStreamFinished: self.procs = text.split("\n")
        .map(l => /^\s*(\d+)\s+(.*?)\s+([\d.]+)$/.exec(l))
        .filter(m => m !== null && m[2] !== "ps")
        .map(m => ({ pid: m[1], name: m[2], mem: m[3] }))
    }
  }
}
