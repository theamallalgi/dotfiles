pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: gh

  // ---------- settings ----------
  // repos are added and removed in the menu ("+"), and saved here
  readonly property string reposPath: Quickshell.env("HOME") + "/.config/quickshell-todo-repos.json"
  // only for repos whose name differs from the local title: { "owner/repo": "Local Title" }
  readonly property var aliases: ({})
  readonly property int staleMs: 5 * 60 * 1000
  readonly property string cachePath: Quickshell.env("HOME") + "/.cache/quickshell-todo-issues.json"

  readonly property string query: "query($owner:String!,$name:String!,$endCursor:String){repository(owner:$owner,name:$name){issues(first:100,after:$endCursor,orderBy:{field:UPDATED_AT,direction:DESC}){pageInfo{hasNextPage endCursor}nodes{number title state url body parent{number}subIssuesSummary{total completed}labels(first:10){nodes{name}}assignees(first:5){nodes{login}}comments{totalCount}milestone{title}closedByPullRequestsReferences(first:1){totalCount}}}}}"

  // ---------- data ----------
  property var repos: []             // "owner/name"
  property var failed: []            // repos whose last fetch failed
  property bool again: false         // the list changed during a fetch
  property var byRepo: ({})          // "owner/name" -> issues
  property double fetchedAt: 0
  property string error: ""
  readonly property bool busy: proc.running
  readonly property var issues: [].concat.apply([], repos.map(r => byRepo[r] ?? []))

  // local title that a repo merges into, or the repo name when there is none
  function groupFor(repo: string, titles: var): string {
    if (aliases[repo] !== undefined) return aliases[repo]
    const name = repo.slice(repo.indexOf("/") + 1)
    const low = name.toLowerCase()
    return titles.find(t => t.toLowerCase() === low) ?? name
  }

  function normalize(repo: string, n: var): var {
    return {
      repo: repo,
      number: n.number,
      title: n.title,
      body: n.body ?? "",
      url: n.url,
      state: n.state === "CLOSED" ? "done"
        : n.closedByPullRequestsReferences.totalCount > 0 ? "active" : "normal",
      labels: n.labels.nodes.map(l => l.name),
      assignees: n.assignees.nodes.map(a => a.login),
      comments: n.comments.totalCount,
      milestone: n.milestone?.title ?? "",
      parent: n.parent?.number ?? 0,
      subTotal: n.subIssuesSummary.total,
      subDone: n.subIssuesSummary.completed
    }
  }

  // one output line per repo: name, tab, array of pages or gh's error text
  function ingest(out: string): void {
    const next = Object.assign({}, byRepo)
    const bad = []
    const missing = []
    let good = 0
    for (const line of out.split("\n")) {
      const tab = line.indexOf("\t")
      if (tab < 0) continue
      const repo = line.slice(0, tab)
      if (repos.indexOf(repo) < 0) continue
      const body = line.slice(tab + 1)
      try {
        const pages = JSON.parse(body)
        next[repo] = [].concat.apply([], pages.map(p => p.data.repository.issues.nodes.map(n => normalize(repo, n))))
        good++
      } catch (e) {
        console.warn("github:", repo, body)
        // never loaded and unknown to GitHub: a typo
        if (byRepo[repo] === undefined && body.includes("Could not resolve to a Repository")) missing.push(repo)
        else bad.push(repo)
      }
    }
    byRepo = next
    missing.forEach(r => remove(r))
    failed = bad
    const notes = []
    if (missing.length > 0) notes.push("Not found, removed: " + missing.join(", "))
    if (bad.length > 0) notes.push("Fetch failed: " + bad.join(", "))
    error = notes.join("  ")
    if (good === 0) return
    fetchedAt = Date.now()
    saveCache()
  }

  function saveCache(): void {
    cache.setText(JSON.stringify({ fetchedAt: fetchedAt, byRepo: byRepo }))
  }

  function login(): string {
    return /^github\.com:[\s\S]*?^[ \t]+user:[ \t]*(\S+)/m.exec(ghHosts.text())?.[1] ?? ""
  }

  // takes "owner/name" or a GitHub URL, a leading "-" removes. Returns an error or ""
  function submit(input: string): string {
    let t = input.trim()
    if (t === "") return ""
    const drop = t.startsWith("-")
    if (drop) t = t.slice(1).trim()
    // checked before URL stripping, so "github.com/owner" is not taken as a repo name
    if (/^[\w.-]+$/.test(t)) {
      const owner = login()
      if (owner === "") return "No gh login found, use owner/name"
      t = `${owner}/${t}`
    }
    t = t.replace(/^(https?:\/\/|git@)?(www\.)?github\.com[\/:]/i, "").replace(/(\.git)?\/*$/, "")
    const m = /^([\w.-]+)\/([\w.-]+)/.exec(t)
    if (!m) return "Use name, owner/name or a GitHub URL"
    const name = m[1] + "/" + m[2]
    const have = repos.find(r => r.toLowerCase() === name.toLowerCase())
    if (drop) {
      if (!have) return "Not in the list: " + name
      remove(have)
    } else {
      if (have) return "Already added: " + have
      repos = [...repos, name]
      saveRepos()
      refresh()
    }
    return ""
  }
  function remove(repo: string): void {
    repos = repos.filter(r => r !== repo)
    failed = failed.filter(r => r !== repo)
    error = failed.length > 0 ? "Fetch failed: " + failed.join(", ") : ""
    const next = Object.assign({}, byRepo)
    delete next[repo]
    byRepo = next
    saveRepos()
    saveCache()
  }
  function saveRepos(): void {
    store.setText(JSON.stringify(repos, null, 2) + "\n")
  }

  function refresh(): void {
    if (repos.length === 0) return
    if (proc.running) { again = true; return }
    proc.running = true
  }
  function refreshIfStale(): void {
    if (Date.now() - fetchedAt > staleMs) refresh()
  }

  Process {
    id: proc
    command: ["sh", "-c",
      "q=$1; shift; for r; do printf '%s\\t' \"$r\"; gh api graphql --paginate --slurp -f query=\"$q\" -f owner=\"${r%/*}\" -f name=\"${r#*/}\" 2>&1 | tr -d '\\n'; echo; done",
      "sh", gh.query, ...gh.repos]
    onRunningChanged: if (!running && gh.again) { gh.again = false; Qt.callLater(gh.refresh) }
    stdout: StdioCollector { onStreamFinished: gh.ingest(text) }
    stderr: StdioCollector { onStreamFinished: if (text !== "") console.warn("github:", text) }
  }

  // login of the active gh account, for the bare "name" shorthand
  FileView {
    id: ghHosts
    path: (Quickshell.env("GH_CONFIG_DIR") || Quickshell.env("HOME") + "/.config/gh") + "/hosts.yml"
    blockLoading: true
    printErrors: false
  }

  // blockLoading: the cache is there on the first frame
  FileView {
    id: cache
    path: gh.cachePath
    blockLoading: true
    printErrors: false
  }
  FileView {
    id: store
    path: gh.reposPath
    blockLoading: true
    printErrors: false
  }
  Component.onCompleted: {
    try {
      const c = JSON.parse(cache.text())
      byRepo = c.byRepo
      fetchedAt = c.fetchedAt
    } catch (e) {}
    // first run: keep the repos that are already cached
    try {
      repos = JSON.parse(store.text())
    } catch (e) {
      repos = Object.keys(byRepo)
      if (repos.length > 0) saveRepos()
    }
  }

  IpcHandler {
    target: "github"
    function refresh(): void { gh.refresh() }
    function repo(name: string): string { return gh.submit(name) || "ok" }
    function status(): string {
      const titles = Todo.listRows.filter(r => r.kind === "head").map(r => r.text)
      const out = gh.repos.map(r => {
        const l = gh.byRepo[r] ?? []
        return r + " -> " + gh.groupFor(r, titles) + ": "
          + l.filter(i => i.state !== "done").length + " open, "
          + l.filter(i => i.state === "done").length + " closed, "
          + l.filter(i => i.parent > 0).length + " sub issues"
      })
      out.push(gh.busy ? "fetching" : gh.fetchedAt > 0 ? "fetched " + new Date(gh.fetchedAt).toLocaleTimeString() : "never fetched")
      if (gh.error !== "") out.push(gh.error)
      return out.join("\n")
    }
  }
}
