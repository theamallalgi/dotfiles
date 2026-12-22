import Quickshell
import Quickshell.Io

// show is "" while picking a series, then holds the chosen series
Mode {
  id: self

  readonly property string baseDir: "/run/media/amal/Windows/Users/Amal/Videos/Television/Series"

  property string show: ""
  property var series: []
  property var episodes: []

  pattern: /^:tv(\s|$)/
  label: show !== "" ? show : "tv"
  canBack: show !== ""
  results: active ? build() : []

  function build(): var {
    const q = term.toLowerCase()

    // stage 1: pick a series
    if (show === "") {
      return series
        .filter(s => s.toLowerCase().includes(q))
        .map(s => ({ label: s, sub: "", value: s }))
    }

    // stage 2: pick the episode to start from; value is the index in the full list
    const showDir = baseDir + "/" + show
    return episodes
      .map((p, i) => {
        const k = p.lastIndexOf("/")
        const dir = p.slice(0, k)
        return {
          label: p.slice(k + 1),
          sub: dir === showDir ? "" : dir.slice(dir.lastIndexOf("/") + 1),
          value: i
        }
      })
      .filter(e => e.label.toLowerCase().includes(q))
  }

  onActiveChanged: {
    if (active) seriesProc.running = true
    else { show = ""; episodes = [] }
  }

  onReset: { show = ""; episodes = [] }

  onStepBack: {
    show = ""
    episodes = []
    fill(":tv ")
  }

  onSelected: item => {
    if (show === "") {
      episodes = []
      show = item.value
      epProc.command = ["bash", "-c",
        'find "$1/$2" -type f -iname "*.mkv" -o -type f -iname "*.mp4" | sort -V',
        "sh", baseDir, item.value]
      epProc.running = true
      fill(":tv ")
      return
    }
    // the chosen episode and everything after it, in natural order
    Quickshell.execDetached(["mpv", "--no-terminal", "--fullscreen"].concat(episodes.slice(item.value)))
    done()
  }

  Process {
    id: seriesProc
    command: ["find", self.baseDir, "-mindepth", "1", "-maxdepth", "1", "-type", "d", "-printf", "%f\\n"]
    stdout: StdioCollector {
      onStreamFinished: self.series = text.split("\n")
        .filter(l => l !== "")
        .sort((a, b) => a.localeCompare(b))
    }
  }

  Process {
    id: epProc
    stdout: StdioCollector {
      onStreamFinished: self.episodes = text.split("\n").filter(l => l !== "")
    }
  }
}
