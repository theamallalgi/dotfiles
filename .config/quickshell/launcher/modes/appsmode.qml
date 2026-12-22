import Quickshell

Mode {
  results: active ? build() : []

  function build(): var {
    const q = term.toLowerCase()
    return [...DesktopEntries.applications.values]
      .filter(a => !a.noDisplay && a.name.toLowerCase().includes(q))
      .sort((a, b) => a.name.localeCompare(b.name))
      .map(a => ({ label: a.name, sub: "", entry: a }))
  }

  onSelected: item => {
    item.entry.execute()
    done()
  }
}
