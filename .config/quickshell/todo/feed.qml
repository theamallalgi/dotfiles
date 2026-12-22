pragma Singleton
import QtQuick
import Quickshell

// local tasks and GitHub issues merged by title. Issue rows have line <= -10 and are read only
Singleton {
  id: feed

  readonly property var merged: build(Todo.listRows, GitHub.byRepo)
  readonly property var listRows: merged.list
  readonly property var items: merged.list.filter(r => r.kind === "item")
  readonly property var repoTitles: merged.repoTitles
  readonly property int openCount: items.filter(r => r.state !== "done").length
  readonly property var columns: Todo.colDefs.map(d =>
    ({ name: d.name, state: d.state, cards: items.filter(r => r.state === d.state) }))

  // parents first, each followed by its sub issues
  function issueRows(issues: var, repoIndex: int, title: string): var {
    const known = new Set(issues.map(i => i.number))
    const kids = new Map()
    for (const i of issues) {
      const parent = known.has(i.parent) ? i.parent : 0
      if (!kids.has(parent)) kids.set(parent, [])
      kids.get(parent).push(i)
    }
    const out = []
    const walk = (parent, level) => {
      const list = kids.get(parent) ?? []
      list.sort((a, b) => (a.state === "done") - (b.state === "done") || a.number - b.number)
      for (const i of list) {
        out.push({ kind: "item", line: -(1000 + repoIndex * 1000000 + i.number),
          text: "#" + i.number + " " + i.title, title: i.title, tags: i.labels, link: i.url,
          state: i.state, done: i.state === "done", ind: level * 2, depth: Math.min(level, 3),
          section: title, issue: i.number, sub: i.parent > 0,
          subDone: i.subDone, subTotal: i.subTotal,
          body: i.body, assignees: i.assignees, comments: i.comments, milestone: i.milestone })
        walk(i.number, level + 1)
      }
    }
    walk(0, 0)
    return out
  }

  // local rows with "2/5" progress on tasks that have nested tasks
  function withProgress(src: var): var {
    const out = src.map(r => Object.assign({}, r))
    const open = []
    for (const r of out) {
      if (r.kind === "head") open.length = 0
      if (r.kind !== "item") continue
      while (open.length > 0 && open[open.length - 1].ind >= r.ind) open.pop()
      for (const p of open) {
        p.subTotal = (p.subTotal ?? 0) + 1
        p.subDone = (p.subDone ?? 0) + (r.done ? 1 : 0)
      }
      open.push(r)
    }
    return out
  }

  function build(local: var, byRepo: var): var {
    const groups = [{ head: null, rows: [] }]
    for (const r of withProgress(local)) {
      if (r.kind === "head") groups.push({ head: r, rows: [] })
      else groups[groups.length - 1].rows.push(r)
    }
    const titles = groups.slice(1).map(g => g.head.text)
    const repoTitles = {}
    GitHub.repos.forEach((repo, n) => {
      const issues = byRepo[repo] ?? []
      if (issues.length === 0) return
      const name = GitHub.groupFor(repo, titles)
      let group = groups.find(g => g.head && g.head.text.toLowerCase() === name.toLowerCase())
      if (!group) {
        group = { head: { kind: "head", line: -(10 + n), text: name, count: 0, total: 0, ind: 0 }, rows: [] }
        groups.push(group)
      }
      repoTitles[group.head.text] = true
      group.head.repo = true
      group.head.total += issues.length
      group.head.count += issues.filter(i => i.state === "done").length
      for (const row of issueRows(issues, n, group.head.text)) group.rows.push(row)
    })
    const list = []
    for (const g of groups) {
      if (g.head) list.push(g.head)
      for (const r of g.rows) list.push(r)
    }
    return { list: list, repoTitles: repoTitles }
  }
}
