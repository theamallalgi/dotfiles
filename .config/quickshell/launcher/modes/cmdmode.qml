Mode {
  pattern: /^:/
  label: "cmd"
  results: active ? build() : []

  readonly property var commands: [
    { label: "tv", sub: "play a series", value: ":tv " },
    { label: "kill", sub: "end a process by name", value: ":kill " }
  ]

  function build(): var {
    const q = term.toLowerCase()
    return commands.filter(c => c.label.startsWith(q))
  }

  onSelected: item => fill(item.value)
}
