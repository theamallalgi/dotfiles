import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import ".."
import "../fx"

PanelWindow {
  id: root
  visible: openFx.shown
  property alias open: openFx.open
  // no anchors or margins: the compositor centers the window.
  // The window is always max size so the panel can animate inside it, the mask
  // makes everything outside the panel click-through (same trick as the launcher).
  readonly property int boardW: Math.round((screen?.width ?? 1920) * TodoStyle.boardWidthRatio)
  readonly property int boardH: Math.round((screen?.height ?? 1080) * TodoStyle.boardHeightRatio)
  readonly property int colW: Math.floor((boardW - TodoStyle.pad * 2
    - TodoStyle.gap * (Todo.colDefs.length - 1)) / Todo.colDefs.length)
  implicitWidth: Math.max(TodoStyle.listW, boardW)
  implicitHeight: Math.max(TodoStyle.bodyH + TodoStyle.inputH + TodoStyle.pad * 2
    + TodoStyle.sectionGap * 4, boardH) + 100
  mask: Region { item: panel }
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay

  property bool prime: false
  WlrLayershell.keyboardFocus: !open ? WlrKeyboardFocus.None
    : prime ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand

  readonly property int panelW: board ? boardW : TodoStyle.listW

  // ---------- state ----------
  property string view: "list"      // "list" | "board" | "notes"
  property string mode: "normal"     // "normal" | "edit" | "add" | "search" | "link"
  property string addAt: "top"       // "top" | "end" | "below" | "above"
  property string addState: "normal"
  property int editLine: -1
  property string pending: ""
  property string status: ""
  property int cur: 0                // row index (list, notes)
  property int bc: 0                 // column index (board)
  property int br: 0                 // card index in column (board)
  property int curLine: -1           // file line of the focused row, survives reloads
  property double closedAt: 0
  property real bodyFade: 1          // 0 -> 1 when the tab changes

  // titles folded in the list and notes tabs (by title text)
  property var folded: []
  property bool reposOpen: false     // repo manager under the header
  property string armed: ""          // repo waiting for a second click to be removed

  property int detailLine: -1        // card whose details are open
  property var marked: []            // lines of multi selected cards
  readonly property var detail: board && detailLine !== -1 ? Feed.items.find(r => r.line === detailLine) ?? null : null
  readonly property string detailBody: {
    if (!detail) return ""
    if (detail.issue !== undefined) return detail.body.replace(/\r/g, "")
    const indent = new RegExp("^\\s{0," + (detail.ind + 2) + "}")
    return Todo.lines.slice(detail.line + 1, Todo.subEnd(Todo.lines, detail.line) + 1)
      .map(s => s.replace(indent, "")).join("\n")
  }
  onViewChanged: { detailLine = -1; marked = [] }

  function showDetail(line: int): void {
    detailLine = detailLine === line ? -1 : line
    detailFlick.contentY = 0
  }
  function scrollDetail(d: int): void {
    const max = Math.max(0, detailFlick.contentHeight - detailFlick.height)
    detailFlick.contentY = Math.max(0, Math.min(max, detailFlick.contentY + d * detailFlick.height / 2))
  }
  function mark(): void {
    const r = selRow()
    if (!board || r?.kind !== "item" || locked(r)) return
    marked = marked.indexOf(r.line) >= 0 ? marked.filter(x => x !== r.line) : [...marked, r.line]
  }

  // search ( / ), n and N jump between matches
  property string query: ""
  property int searchFrom: -1        // file line focused when / was pressed

  // board filter
  property var activeTags: []        // picked tags
  property bool filterOpen: false    // chip bar visible
  property bool filtering: false     // keyboard is inside the chip bar
  property int fc: 0                 // focused chip
  property var activeTitles: []      // picked titles (a card must be in one of them)

  // focus remembered per tab, restored when you come back to it
  property var memo: ({})
  property string ok: ""             // neutral footer message (copied)

  signal focusMoved()

  readonly property bool board: view === "board"
  readonly property var source: view === "notes" ? Todo.noteRows : Feed.listRows
  readonly property var allRows: view === "notes" || filterCount === 0 ? source : filtered(source)
  // rows of folded titles are hidden, the title row stays
  readonly property var rows: {
    const out = []
    let hide = false
    for (const r of allRows) {
      if (r.kind === "head") { hide = folded.indexOf(r.text) >= 0; out.push(r) }
      else if (!hide) out.push(r)
    }
    return out
  }

  // every tag in use
  readonly property var tagNames: {
    const seen = []
    for (const it of Feed.items)
      for (const t of it.tags)
        if (seen.indexOf(t) < 0) seen.push(t)
    return seen.sort()
  }
  // every title that has tasks, in file order
  readonly property var titleNames: {
    const seen = []
    for (const it of Feed.items)
      if (it.section !== "" && seen.indexOf(it.section) < 0) seen.push(it.section)
    return seen
  }
  // filter chips: "all", then titles, then tags
  readonly property var chipList: [{ kind: "all", name: "all" }]
    .concat(titleNames.map(n => ({ kind: "title", name: n })), tagNames.map(n => ({ kind: "tag", name: n })))
  onChipListChanged: fc = Math.max(0, Math.min(fc, chipList.length - 1))
  readonly property var activeFilter: activeTags.filter(t => tagNames.indexOf(t) >= 0)
  readonly property var activeTitleFilter: activeTitles.filter(t => titleNames.indexOf(t) >= 0)
  readonly property int filterCount: activeFilter.length + activeTitleFilter.length
  // inside a group a card needs any picked chip, when both groups are used it needs one of each
  readonly property var cols: filterCount === 0 ? Feed.columns
    : Feed.columns.map(c => ({ name: c.name, state: c.state, cards: c.cards.filter(passes) }))

  // inside a filter any picked chip matches, when both filters are used a task needs one of each
  function passes(it: var): bool {
    return (activeTitleFilter.length === 0 || activeTitleFilter.indexOf(it.section) >= 0)
      && (activeFilter.length === 0 || it.tags.some(t => activeFilter.indexOf(t) >= 0))
  }
  // matching tasks, with their title and notes
  function filtered(src: var): var {
    const out = []
    let head = null
    let keep = false
    for (const r of src) {
      if (r.kind === "head") { head = r; keep = false; continue }
      if (r.kind === "item") keep = passes(r)
      if (!keep) continue
      if (head) { out.push(head); head = null }
      out.push(r)
    }
    return out
  }
  // GitHub rows are read only
  function locked(r: var): bool {
    if (!r || r.line > -10) return false
    status = "GitHub rows are read only"
    return true
  }

  readonly property string footerText: {
    const h = TodoStyle.showHints
    if (status !== "") return status
    if (ok !== "") return ok
    if (GitHub.busy) return "Syncing GitHub"
    if (marked.length > 0 && pending === "" && mode === "normal")
      return marked.length + " marked  alt+h/l move  z archive  dd delete  esc clear"
    if (pending !== "") return pending + " - " + (pending === "d" ? (headRepos(selRow()).length > 0 ? "press d again to remove the repo" : "press d again to delete")
      : pending === "y" ? "press y again to copy" : "gg jump to top  gx open link")
    if (mode === "repo") return "-- REPO --  enter add  -name removes  esc cancel"
    if (reposOpen && GitHub.error !== "") return GitHub.error
    if (mode === "edit") return "-- INSERT --" + (h ? "  enter save  esc save  ctrl+c discard" : "")
    if (mode === "link") return "-- LINK --" + (h ? "  enter save  esc save  ctrl+c discard  empty removes" : "")
    if (mode === "add") return "-- APPEND --" + (h ? "  enter next  esc done  ctrl+c discard" : "")
    if (mode === "search") return "-- SEARCH --  " + hitInfo() + (h ? "  enter keep  esc cancel" : "")
    if (filtering) return "-- FILTER --" + (h ? "  h/l move  space toggle  c clear  esc done" : "")
    if (query !== "") return hitInfo() + (h ? "  n/N next/prev  esc clear" : "")
    if (!h) return ""
    return board ? "hjkl move  [/] column  alt+h/l state  alt+j/k order  a/A/o/O add  enter done  x link  gx open  / search  f filter  yy copy  z archive  dd del  u undo"
      : "j/k move  [/] title  enter fold/done  x link  gx open  i edit  a/A/o/O add  alt+j/k order  / search  yy copy  z archive  dd del  u undo"
  }

  function selRow(): var { return board ? cols[bc]?.cards[br] : rows[cur] }

  // re-find the focused row after any change to the file
  function sync(): void {
    if (board) {
      for (let c = 0; c < cols.length; c++) {
        const r = cols[c].cards.findIndex(x => x.line === curLine)
        if (r >= 0) { bc = c; br = r; return }
      }
      bc = Math.max(0, Math.min(bc, cols.length - 1))
      br = Math.max(0, Math.min(br, (cols[bc]?.cards.length ?? 1) - 1))
      curLine = cols[bc]?.cards[br]?.line ?? -1
    } else {
      const i = rows.findIndex(r => r.line === curLine)
      if (i >= 0) { cur = i; return }
      cur = Math.max(0, Math.min(cur, rows.length - 1))
      curLine = rows[cur]?.line ?? -1
    }
  }

  Connections {
    target: Todo
    function onChanged(f: int): void {
      root.marked = []
      if (f >= 0) root.curLine = f
      else if (f === -2) root.curLine = -1   // keep the position, not the row
      root.sync()
      root.focusMoved()
    }
  }

  Connections {
    target: GitHub
    function onByRepoChanged(): void {
      Qt.callLater(() => { root.sync(); root.focusMoved() })
    }
  }

  // keep the focused row in view after jumps, moves between columns and reorders
  Connections {
    target: root
    function onFocusMoved(): void {
      Qt.callLater(() => {
        if (root.board) colView.positionViewAtIndex(root.bc, ListView.Contain)
        else if (root.rows.length > 0) list.positionViewAtIndex(root.cur, ListView.Contain)
      })
    }
  }

  // ---------- navigation ----------
  function move(d: int): void {
    detailLine = -1
    if (board) {
      const n = cols[bc]?.cards.length ?? 0
      if (n === 0) return
      br = Math.max(0, Math.min(n - 1, br + d))
      curLine = cols[bc].cards[br].line
    } else {
      if (rows.length === 0) return
      cur = Math.max(0, Math.min(rows.length - 1, cur + d))
      curLine = rows[cur].line
      list.positionViewAtIndex(cur, ListView.Contain)
    }
  }
  function moveCol(d: int): void {
    if (!board) return
    detailLine = -1
    bc = Math.max(0, Math.min(cols.length - 1, bc + d))
    br = Math.max(0, Math.min(br, cols[bc].cards.length - 1))
    curLine = cols[bc].cards[br]?.line ?? -1
    colView.positionViewAtIndex(bc, ListView.Contain)
  }
  function jump(top: bool): void {
    detailLine = -1
    if (board) {
      br = top ? 0 : Math.max(0, (cols[bc]?.cards.length ?? 1) - 1)
      curLine = cols[bc]?.cards[br]?.line ?? -1
    } else {
      cur = top ? 0 : Math.max(0, rows.length - 1)
      curLine = rows[cur]?.line ?? -1
      list.positionViewAtIndex(cur, ListView.Contain)
    }
  }
  // ] next title, [ previous title (list and notes). On the board it moves between column titles
  function jumpTitle(d: int): void {
    if (board) { moveCol(d); return }
    for (let i = cur + d; i >= 0 && i < rows.length; i += d) {
      if (rows[i].kind !== "head") continue
      cur = i
      curLine = rows[i].line
      list.positionViewAtIndex(i, ListView.Contain)
      return
    }
  }
  function setView(v: string): void {
    const changed = v !== view
    if (changed) remember()
    view = v
    status = ""
    filtering = false
    if (changed) recall()
    sync()
    if (changed) {
      fade.restart()
      focusMoved()
      if (!board) keepScroll(memo[view]?.y ?? 0)
    }
  }
  // each tab keeps its own focus, the row is found again by line and text since lines shift
  function remember(): void {
    memo[view] = { line: curLine, text: selRow()?.text ?? "", cur: cur, bc: bc, br: br, y: board ? 0 : list.contentY }
  }
  // a tab that was never visited starts at its own top, it does not inherit the focus of the tab before it
  function recall(): void {
    const m = memo[view]
    if (!m) { curLine = -1; cur = 0; bc = 0; br = 0; return }
    const pool = nav()
    let hit = pool.find(r => r.line === m.line && r.text === m.text)
    if (!hit && m.text !== "") {
      let best = Infinity
      for (const r of pool)
        if (r.text === m.text && Math.abs(r.line - m.line) < best) { best = Math.abs(r.line - m.line); hit = r }
    }
    curLine = hit ? hit.line : m.line
    cur = m.cur; bc = m.bc; br = m.br
  }
  function cycle(): void { setView(view === "list" ? "board" : view === "board" ? "notes" : "list") }

  // ---------- board filter ----------
  function pickTag(t: string): void {
    const i = activeTags.indexOf(t)
    activeTags = i >= 0 ? activeTags.filter(x => x !== t) : [...activeTags, t]
    sync()
  }
  function pickTitle(t: string): void {
    const i = activeTitles.indexOf(t)
    activeTitles = i >= 0 ? activeTitles.filter(x => x !== t) : [...activeTitles, t]
    sync()
  }
  function clearFilter(): void {
    activeTags = []
    activeTitles = []
    sync()
  }
  // chip 0 is "all": clears the filter, the others toggle (any number can be on)
  function pickChip(i: int): void {
    if (i <= 0) { clearFilter(); return }
    const c = chipList[i]
    if (!c) return
    if (c.kind === "title") pickTitle(c.name)
    else pickTag(c.name)
  }
  function toggleFilter(): void {
    filterOpen = !filterOpen
    filtering = filterOpen
  }
  function endFilter(): void {
    filtering = false
    if (filterCount === 0) filterOpen = false
  }
  function handleFilter(e: var): bool {
    const k = e.key
    const t = e.text
    const n = chipList.length
    if (k === Qt.Key_Escape || t === "f" || t === "q") endFilter()
    else if (k === Qt.Key_Down || t === "j") {
      if (fc <= titleNames.length && tagNames.length > 0) fc = titleNames.length + 1 + Math.min(fc, tagNames.length - 1)
    }
    else if (k === Qt.Key_Up || t === "k") {
      if (fc > titleNames.length) fc = Math.min(fc - titleNames.length - 1, titleNames.length)
    }
    else if (k === Qt.Key_Left || t === "h") fc = Math.max(0, fc - 1)
    else if (k === Qt.Key_Right || t === "l") fc = Math.max(0, Math.min(n - 1, fc + 1))
    else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space || t === "x") pickChip(Math.min(fc, n - 1))
    else if (t === "c") clearFilter()
    return true
  }

  // ---------- actions ----------
  // titles fold or unfold, tasks flip between done and normal
  function toggle(): void {
    const r = selRow()
    if (r?.kind === "head") { toggleFold(r.text); return }
    if (r?.kind !== "item" || locked(r)) return
    const y = list.contentY
    Todo.toggle(r.line)
    if (!board) keepScroll(y)
  }
  function toggleFold(title: string): void {
    const y = list.contentY
    folded = folded.indexOf(title) >= 0 ? folded.filter(x => x !== title) : [...folded, title]
    sync()
    keepScroll(y)
  }
  // a new model resets the list to the top, put it back where it was and keep the focus visible
  function keepScroll(y: real): void {
    const apply = () => {
      list.forceLayout()
      list.contentY = Math.max(list.originY, Math.min(y, list.originY + Math.max(0, list.contentHeight - list.height)))
      if (rows.length > 0) list.positionViewAtIndex(cur, ListView.Contain)
    }
    apply()
    Qt.callLater(apply)
  }
  // unfold the title above a row, used when a search lands inside a folded title
  function revealRow(line: int): void {
    const i = allRows.findIndex(r => r.line === line)
    if (i < 0 || allRows[i].kind === "head") return
    for (let j = i - 1; j >= 0; j--) {
      if (allRows[j].kind !== "head") continue
      const title = allRows[j].text
      if (folded.indexOf(title) >= 0) folded = folded.filter(x => x !== title)
      return
    }
  }
  // board only: move the card to the next or previous state column
  function shift(d: int): void {
    const r = selRow()
    const c = bc + d
    if (board && marked.length > 0) {
      if (c >= 0 && c < cols.length) Todo.bulk(marked, "state", cols[c].state)
      return
    }
    if (!board || r?.kind !== "item" || c < 0 || c >= cols.length || locked(r)) return
    Todo.setState(r.line, cols[c].state)
  }
  // change the order of a row among its siblings, a title moves with all its contents
  function reorder(d: int): void {
    const r = selRow()
    if (!r || locked(r)) return
    if (!Todo.shiftRow(r.line, d, board)) status = "Nothing to swap with"
  }
  // repos that merge into the focused title
  function headRepos(r: var): var {
    if (r?.kind !== "head" || !r.repo) return []
    const low = r.text.toLowerCase()
    return GitHub.repos.filter(x => GitHub.groupFor(x, []).toLowerCase() === low)
  }
  function del(): void {
    const r = selRow()
    if (marked.length > 0) { Todo.bulk(marked, "remove", ""); return }
    const repos = headRepos(r)
    if (repos.length > 0) {
      // repo-only titles have made-up line numbers that shift, so keep the position instead
      if (r.line <= -10) curLine = -1
      repos.forEach(x => GitHub.remove(x))
      status = "Removed " + repos.join(", ") + (r.line >= 0 ? "  dd again deletes the local tasks" : "")
      return
    }
    if (r && !locked(r)) Todo.remove(r.line)
  }
  // hides the row from list, board and notes, the file keeps it. A title takes everything under it
  function archive(): void {
    const r = selRow()
    if (marked.length > 0) Todo.bulk(marked, "archive", "")
    else if (r && !locked(r)) Todo.archive(r.line)
  }
  function copy(): void {
    const r = selRow()
    if (!r) return
    Quickshell.execDetached(["wl-copy", "--", r.text])
    ok = "Copied"
  }
  // x: type or change the one link of a task (empty removes it)
  function editLink(): void {
    const r = selRow()
    if (r?.kind !== "item") { status = "Links go on tasks"; return }
    if (locked(r)) return
    begin("link", r.link ?? "", "")
  }
  // gx: open the link of the focused task in the browser
  function openLink(): void {
    const r = selRow()
    if (r?.kind !== "item") return
    if ((r.link ?? "") === "") { status = "No link on this task"; return }
    Quickshell.execDetached([...Todo.openCmd, Todo.linkUrl(r.link)])
    ok = "Opened"
  }

  // ---------- search ----------
  function nav(): var { return board ? [].concat.apply([], cols.map(c => c.cards)) : allRows }
  function hitList(): var {
    const q = query.toLowerCase()
    const out = []
    if (q === "") return out
    nav().forEach((r, i) => { if (r.text.toLowerCase().indexOf(q) >= 0) out.push(i) })
    return out
  }
  function hitInfo(): string {
    const hs = hitList()
    const here = nav().findIndex(r => r.line === curLine)
    return "/" + query + "  " + (hs.indexOf(here) + 1) + "/" + hs.length
  }
  function gotoLine(line: int): void {
    if (!board) revealRow(line)
    curLine = line
    sync()
    focusMoved()
  }
  // dir 1 / -1; incl: a hit on the start row counts (live search while typing)
  function jumpHit(dir: int, incl: bool): void {
    const hs = hitList()
    if (hs.length === 0) { if (!incl) status = query === "" ? "No search yet" : "No match: " + query; return }
    const s = nav()
    const here = s.findIndex(r => r.line === (incl ? searchFrom : curLine))
    const pick = dir > 0
      ? (hs.find(i => incl ? i >= here : i > here) ?? hs[0])
      : ([...hs].reverse().find(i => i < here) ?? hs[hs.length - 1])
    gotoLine(s[pick].line)
  }
  function jumpSearch(q: string): void {
    query = q
    jumpHit(1, true)
  }
  function startSearch(): void {
    mode = "search"
    status = ""
    searchFrom = curLine
    query = ""
    input.text = ""
    Qt.callLater(() => input.forceActiveFocus())
  }
  function endSearch(keep: bool): void {
    const empty = input.text === ""
    mode = "normal"
    input.text = ""
    keys.forceActiveFocus()
    if (keep && !empty) return
    query = ""
    if (!keep && searchFrom >= 0) gotoLine(searchFrom)
  }

  function begin(m: string, text: string, at: string): void {
    mode = m
    addAt = at
    addState = board ? (cols[bc]?.state ?? "normal") : "normal"
    editLine = selRow()?.line ?? -1
    status = ""
    input.text = text
    Qt.callLater(() => { input.forceActiveFocus(); input.cursorPosition = input.text.length })
  }
  function edit(clear: bool): void {
    const r = selRow()
    if (r && !locked(r)) begin("edit", clear ? "" : r.text, "")
  }
  function append(at: string): void { begin("add", "", at) }   // top | end | below | above

  function addRepo(): void {
    reposOpen = true
    begin("repo", "", "")
  }

  function finish(save: bool, again: bool): void {
    const m = mode
    const t = input.text
    mode = "normal"
    input.text = ""
    keys.forceActiveFocus()
    if (!save) return
    if (m === "repo") status = GitHub.submit(t)
    else if (m === "edit") Todo.edit(editLine, t)
    else if (m === "link") Todo.setLink(editLine, t)
    else if (m === "add") {
      const r = selRow()
      if (r && r.line <= -10 && t.trim() !== "") addToTitle(r.kind === "head" ? r.text : r.section, t)
      else Todo.add(curLine, t, { at: addAt, view: view, state: addState })
      if (again && t.trim() !== "") append("below")
    }
  }

  function addToTitle(title: string, text: string): void {
    const find = () => Todo.listRows.find(x => x.kind === "head" && x.text.toLowerCase() === title.toLowerCase())
    if (!find()) Todo.add(-1, "# " + title, { view: "list" })
    Todo.add(find().line, text, { at: "end", view: view, state: addState })
  }

  function handle(e: var): bool {
    const k = e.key
    if (k === Qt.Key_Shift || k === Qt.Key_Control || k === Qt.Key_Alt || k === Qt.Key_Meta) return false
    if (e.modifiers & Qt.ControlModifier) {
      if (k === Qt.Key_R) { Todo.redo(); return true }
      if (detail && (k === Qt.Key_D || k === Qt.Key_U)) { scrollDetail(k === Qt.Key_D ? 1 : -1); return true }
      return false
    }
    status = ""
    ok = ""
    const t = e.text
    if (filtering) return handleFilter(e)
    if (e.modifiers & Qt.AltModifier) {
      switch (k) {
      case Qt.Key_J: reorder(1); return true
      case Qt.Key_K: reorder(-1); return true
      case Qt.Key_H: shift(-1); return true
      case Qt.Key_L: shift(1); return true
      }
      return false
    }
    if (pending !== "") {
      const p = pending
      pending = ""
      pendTimer.stop()
      if (p === "d" && t === "d") { del(); return true }
      if (p === "y" && t === "y") { copy(); return true }
      if (p === "g" && t === "g") { jump(true); return true }
      if (p === "g" && t === "x") { openLink(); return true }
      if (k === Qt.Key_Escape) return true
    }
    switch (k) {
    case Qt.Key_Escape:
      if (detailLine !== -1) detailLine = -1
      else if (reposOpen) reposOpen = false
      else if (marked.length > 0) marked = []
      else if (query !== "") query = ""
      else open = false
      return true
    case Qt.Key_Down: move(1); return true
    case Qt.Key_Up: move(-1); return true
    case Qt.Key_Left: moveCol(-1); return true
    case Qt.Key_Right: moveCol(1); return true
    case Qt.Key_Tab: cycle(); return true
    case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space: toggle(); return true
    }
    switch (t) {
    case "j": move(1); return true
    case "k": move(-1); return true
    case "h": moveCol(-1); return true
    case "l": moveCol(1); return true
    case "]": jumpTitle(1); return true
    case "[": jumpTitle(-1); return true
    case "G": jump(false); return true
    case "d": case "g": case "y": pending = t; pendTimer.restart(); return true
    case "z": archive(); return true
    case "v": mark(); return true
    case "+": addRepo(); return true
    case "K": if (board && selRow()) showDetail(selRow().line); return true
    case "i": edit(false); return true
    case "I": edit(true); return true
    case "a": append("top"); return true
    case "A": append("end"); return true
    case "o": append("below"); return true
    case "O": append("above"); return true
    case "x": editLink(); return true
    case "u": Todo.undo(); return true
    case "R": GitHub.refresh(); return true
    case "/": startSearch(); return true
    case "n": jumpHit(1, false); return true
    case "N": jumpHit(-1, false); return true
    case "f": if (view !== "notes") { filterOpen = true; filtering = true } return true
    case "e": Quickshell.execDetached([...Todo.editCmd, Todo.path]); open = false; return true
    case "1": setView("list"); return true
    case "2": setView("board"); return true
    case "3": setView("notes"); return true
    case "q": open = false; return true
    }
    return false
  }

  Timer { id: pendTimer; interval: 900; onTriggered: root.pending = "" }

  // ---------- window plumbing (same as btmenu) ----------
  onOpenChanged: {
    if (!open) { closedAt = Date.now(); mode = "normal"; pending = ""; filtering = false; query = ""; detailLine = -1; marked = []; reposOpen = false; return }
    mode = "normal"; status = ""; ok = ""
    sync()
    GitHub.refreshIfStale()
  }
  onVisibleChanged: if (visible) Qt.callLater(() => keys.forceActiveFocus())

  Connections {
    target: root
    function onOpenChanged(): void {
      root.prime = root.open
      if (root.open) primeTimer.restart(); else primeTimer.stop()
    }
  }
  Timer { id: primeTimer; interval: 100; onTriggered: root.prime = false }

  IpcHandler {
    target: "todo"
    function add(text: string): void { Todo.add(-1, text, { at: "end", view: "board", state: "normal" }) }
    function toggle(): void {
      if (!root.open && Date.now() - root.closedAt < 300) return
      root.open = !root.open
    }
  }

  HyprlandFocusGrab {
    windows: [root]
    active: root.open && root.visible && !root.prime
    onCleared: root.open = false
  }

  SequentialAnimation {
    id: fade
    PropertyAction { target: root; property: "bodyFade"; value: 0 }
    NumberAnimation { target: root; property: "bodyFade"; to: 1; duration: TodoStyle.fadeMs; easing.type: Easing.OutCubic }
  }

  // small colored label: tags, the title name on cards, filter chips (glyph: optional icon in front)
  component TagChip: Rectangle {
    id: chip
    property string text: ""
    property string glyph: ""
    property color bg: "#5a6585"
    property color fg: "#f2f4ff"
    property bool dim: false
    property bool interactive: false
    property real maxW: -1
    property int caps: Font.MixedCase
    signal clicked()

    implicitWidth: {
      const w = (chip.glyph !== "" ? gl.implicitWidth + TodoStyle.tagGlyphGap : 0) + lbl.implicitWidth + TodoStyle.tagPadX * 2
      return maxW > 0 ? Math.min(w, maxW) : w
    }
    implicitHeight: lbl.implicitHeight + TodoStyle.tagPadY * 2
    radius: TodoStyle.tagRadius
    color: bg
    opacity: dim ? 0.55 : 1
    Behavior on opacity { NumberAnimation { duration: TodoStyle.hoverMs } }

    Text {
      id: gl
      visible: chip.glyph !== ""
      anchors { left: parent.left; leftMargin: TodoStyle.tagPadX; verticalCenter: parent.verticalCenter }
      text: chip.glyph
      color: chip.fg
      font { family: TodoStyle.fontIcon; pointSize: TodoStyle.sizeTagGlyph }
    }
    Text {
      id: lbl
      anchors {
        left: gl.visible ? gl.right : parent.left
        leftMargin: gl.visible ? TodoStyle.tagGlyphGap : TodoStyle.tagPadX
        right: parent.right; rightMargin: TodoStyle.tagPadX
        verticalCenter: parent.verticalCenter
      }
      horizontalAlignment: gl.visible ? Text.AlignLeft : Text.AlignHCenter
      elide: Text.ElideRight
      text: chip.text
      color: chip.fg
      font { family: TodoStyle.fontMain; pointSize: TodoStyle.sizeTag; bold: true; capitalization: chip.caps }
    }
    MouseArea {
      anchors.fill: parent
      enabled: chip.interactive
      cursorShape: Qt.PointingHandCursor
      onClicked: chip.clicked()
    }
  }

  // ---------- ui ----------
  Rectangle {
    id: panel
    // centered in the max-size window, width and height animate like the launcher list
    x: Math.round((parent.width - width) / 2)
    y: Math.round((parent.height - height) / 2)
    width: root.panelW
    height: col.implicitHeight + TodoStyle.pad * 2
    clip: true
    Behavior on width { NumberAnimation { duration: TodoStyle.animMs; easing.type: Easing.OutCubic } }
    Behavior on height { NumberAnimation { duration: TodoStyle.animMs; easing.type: Easing.OutCubic } }
    radius: TodoStyle.panelRadius
    border { width: TodoStyle.panelBorderW; color: TodoStyle.panelBorder }
    gradient: Gradient {
      GradientStop { position: 0.0; color: TodoStyle.panelTop }
      GradientStop { position: 1.0; color: TodoStyle.panelBottom }
    }

    Item {
      id: keys
      focus: true
      Keys.onPressed: e => { e.accepted = root.handle(e) }
    }

    Column {
      id: col
      x: TodoStyle.pad; y: TodoStyle.pad
      width: parent.width - TodoStyle.pad * 2
      spacing: TodoStyle.sectionGap

      // header: view tabs, filter button and open count
      Item {
        width: parent.width
        height: tabs.implicitHeight
        Row {
          id: tabs
          spacing: 8
          Repeater {
            model: [{ v: "list", k: "1", n: "List" }, { v: "board", k: "2", n: "Board" }, { v: "notes", k: "3", n: "Notes" }]
            delegate: Rectangle {
              id: tab
              required property var modelData
              readonly property bool active: root.view === modelData.v
              readonly property bool hovered: tabArea.containsMouse
              implicitWidth: tabLabel.implicitWidth + TodoStyle.tabPadX * 2
              implicitHeight: tabLabel.implicitHeight + TodoStyle.tabPadY * 2
              radius: TodoStyle.tabRadius
              color: active ? (hovered ? TodoStyle.tabBgActiveHover : TodoStyle.tabBgActive)
                : (hovered ? TodoStyle.tabBgHover : TodoStyle.tabBg)
              Behavior on color { ColorAnimation { duration: TodoStyle.hoverMs } }
              Text {
                id: tabLabel
                anchors.centerIn: parent
                text: (TodoStyle.showTabNumbers ? tab.modelData.k + " " : "") + tab.modelData.n
                color: tab.active ? TodoStyle.tabActive : TodoStyle.tabInactive
                font { family: TodoStyle.fontHead; pointSize: TodoStyle.sizeTab; bold: TodoStyle.boldTab; capitalization: TodoStyle.tabCaps }
              }
              MouseArea {
                id: tabArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.setView(tab.modelData.v)
              }
            }
          }
        }
        Text {
          id: openCount
          anchors { right: parent.right; verticalCenter: parent.verticalCenter }
          text: Feed.openCount + " open"
          color: TodoStyle.countText
          font { family: TodoStyle.fontHead; pointSize: TodoStyle.sizeCount; bold: TodoStyle.boldTab }
        }
        Rectangle {
          id: repoBtn
          anchors { right: filterBtn.visible ? filterBtn.left : openCount.left; rightMargin: filterBtn.visible ? 8 : 12; verticalCenter: parent.verticalCenter }
          width: repoLabel.implicitWidth + TodoStyle.tabPadX * 2
          height: repoLabel.implicitHeight + TodoStyle.tabPadY * 2
          radius: TodoStyle.tabRadius
          color: root.reposOpen ? TodoStyle.tabBgActive : repoArea.containsMouse ? TodoStyle.tabBgHover : TodoStyle.tabBg
          Text {
            id: repoLabel
            anchors.centerIn: parent
            text: TodoStyle.repoGlyph
            color: root.reposOpen ? TodoStyle.tabActive : TodoStyle.tabInactive
            font { family: TodoStyle.fontIcon; pointSize: TodoStyle.sizeIcon }
          }
          MouseArea {
            id: repoArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: { root.reposOpen = !root.reposOpen; root.armed = "" }
          }
        }
        // board only
        Rectangle {
          id: filterBtn
          visible: root.view !== "notes"
          readonly property bool on: root.filterOpen || root.filterCount > 0
          readonly property bool hovered: filterArea.containsMouse
          anchors { right: openCount.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
          width: filterLabel.implicitWidth + TodoStyle.tabPadX * 2
          height: filterLabel.implicitHeight + TodoStyle.tabPadY * 2
          radius: TodoStyle.tabRadius
          color: on ? (hovered ? TodoStyle.tabBgActiveHover : TodoStyle.tabBgActive)
            : (hovered ? TodoStyle.tabBgHover : TodoStyle.tabBg)
          Behavior on color { ColorAnimation { duration: TodoStyle.hoverMs } }
          Text {
            id: filterLabel
            anchors.centerIn: parent
            text: "\udb80\ude33" + (root.filterCount > 0 ? " " + root.filterCount : "")
            color: filterBtn.on ? TodoStyle.tabActive : TodoStyle.tabInactive
            font { family: TodoStyle.fontIcon; pointSize: TodoStyle.sizeIcon }
          }
          MouseArea {
            id: filterArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggleFilter()
          }
        }
      }

      // repos: click one twice to remove it
      Flow {
        visible: root.reposOpen
        width: parent.width
        spacing: TodoStyle.tagGap + 2
        Repeater {
          model: GitHub.repos
          delegate: TagChip {
            required property string modelData
            readonly property bool armed: root.armed === modelData
            readonly property bool bad: GitHub.failed.indexOf(modelData) >= 0
            text: armed ? "remove " + modelData + "?"
              : modelData + "  " + (bad ? "failed" : (GitHub.byRepo[modelData]?.length ?? "..."))
            glyph: TodoStyle.repoGlyph
            maxW: col.width
            bg: armed || bad ? TodoStyle.delBg : TodoStyle.issueChipBg
            fg: armed || bad ? TodoStyle.delChipText : TodoStyle.textOn(bg)
            interactive: true
            onClicked: {
              if (armed) { GitHub.remove(modelData); root.armed = "" }
              else root.armed = modelData
            }
          }
        }
        TagChip {
          text: "+ add repo"
          bg: TodoStyle.pickedBg
          fg: TodoStyle.pickedFg
          interactive: true
          onClicked: root.addRepo()
        }
      }

      // two filters: titles and repos, then labels. "all" clears both
      component FilterChip: TagChip {
        property var chip
        property int chipIndex
        readonly property bool isAll: chip.kind === "all"
        readonly property bool isTitle: chip.kind === "title"
        readonly property bool picked: isAll ? root.filterCount === 0
          : isTitle ? root.activeTitleFilter.indexOf(chip.name) >= 0
          : root.activeFilter.indexOf(chip.name) >= 0
        text: isAll ? "all" : isTitle ? chip.name : TodoStyle.tagSymbol + chip.name
        glyph: !isTitle ? "" : Feed.repoTitles[chip.name] ? TodoStyle.repoGlyph : TodoStyle.titleGlyph
        caps: isAll ? Font.MixedCase : isTitle ? TodoStyle.titleCaps : TodoStyle.boardTagCaps
        maxW: col.width
        readonly property bool lit: hover.hovered || (root.filtering && chipIndex === root.fc)
        bg: picked ? (lit ? TodoStyle.pickedFocusBg : TodoStyle.pickedBg)
          : lit ? TodoStyle.filterFocusBg
          : isAll ? TodoStyle.filterAllBg : isTitle ? TodoStyle.titleBg(chip.name) : TodoStyle.tagBg(chip.name)
        fg: picked ? TodoStyle.pickedFg : lit ? TodoStyle.filterFocusFg : TodoStyle.textOn(bg)
        dim: root.filterCount > 0 && !picked && !lit
        HoverHandler { id: hover }
        interactive: true
        onClicked: { root.fc = chipIndex; root.pickChip(chipIndex) }
      }
      Column {
        visible: root.view !== "notes" && root.filterOpen
        width: parent.width
        spacing: TodoStyle.tagGap + 4
        Flow {
          width: parent.width
          spacing: TodoStyle.tagGap + 2
          Repeater {
            model: root.chipList.slice(0, root.titleNames.length + 1)
            delegate: FilterChip {
              required property var modelData
              required property int index
              chip: modelData
              chipIndex: index
            }
          }
        }
        Flow {
          width: parent.width
          spacing: TodoStyle.tagGap + 2
          Repeater {
            model: root.chipList.slice(root.titleNames.length + 1)
            delegate: FilterChip {
              required property var modelData
              required property int index
              chip: modelData
              chipIndex: root.titleNames.length + 1 + index
            }
          }
        }
      }

      // list and notes view
      FontMetrics {
        id: rowFm
        font { family: TodoStyle.fontMain; pointSize: TodoStyle.sizeItem; bold: TodoStyle.boldItem }
      }
      ListView {
        id: list
        visible: !root.board && root.rows.length > 0
        opacity: root.bodyFade
        width: parent.width
        height: Math.min(contentHeight, TodoStyle.bodyH)
        model: root.rows
        spacing: TodoStyle.rowGap
        clip: true
        cacheBuffer: 4000
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height

        delegate: Rectangle {
          id: row
          required property var modelData
          required property int index
          readonly property bool focused: index === root.cur
          readonly property bool deleting: focused && root.pending === "d"
          readonly property bool isHead: modelData.kind === "head"
          readonly property bool isItem: modelData.kind === "item"
          readonly property bool done: isItem && modelData.state === "done"
          readonly property bool isIssue: isItem && modelData.issue !== undefined
          readonly property string progress: isItem && modelData.subTotal > 0
            ? "  " + modelData.subDone + "/" + modelData.subTotal : ""
          readonly property bool active: isItem && modelData.state === "active"
          readonly property bool hovered: rowArea.containsMouse
          readonly property bool hasLink: isItem && !isIssue && (modelData.link ?? "") !== ""
          readonly property bool hl: isItem && TodoStyle.highlightKeywords && !deleting

          readonly property color bg: deleting ? TodoStyle.delBg
            : isHead ? (focused ? TodoStyle.headBgFocus : hovered ? TodoStyle.headBgHover : TodoStyle.headBg)
            : isItem ? (done ? (focused ? TodoStyle.doneBgFocus : TodoStyle.doneBg)
                : active ? (focused ? TodoStyle.activeBgFocus : TodoStyle.activeBg)
                : (focused ? TodoStyle.itemBgFocus : TodoStyle.itemBg))
            : (focused ? TodoStyle.noteBgFocus : TodoStyle.noteBg)
          // focus is a bg change now, so the border follows the bg instead of changing color
          readonly property color edge: deleting ? TodoStyle.delBorder
            : isHead ? TodoStyle.headBorder
            : focused ? bg
            : isItem ? (done ? TodoStyle.doneBorder : active ? TodoStyle.activeBorder : TodoStyle.itemBorder)
            : TodoStyle.noteBorder
          readonly property color fg: deleting ? TodoStyle.delText
            : isHead ? (focused ? TodoStyle.headTextFocus : TodoStyle.headText)
            : isItem ? (done ? (focused ? TodoStyle.doneTextFocus : TodoStyle.doneText)
                : active ? (focused ? TodoStyle.activeTextFocus : TodoStyle.activeText)
                : (focused ? TodoStyle.itemTextFocus : TodoStyle.itemText))
            : (focused ? TodoStyle.noteTextFocus : TodoStyle.noteText)

          width: list.width
          height: isHead ? TodoStyle.headH : TodoStyle.rowH
          radius: TodoStyle.rowRadius
          color: bg
          border { width: TodoStyle.borderW; color: edge }
          Behavior on color { ColorAnimation { duration: TodoStyle.hoverMs } }

          // fold arrow on titles
          Text {
            id: fold
            visible: row.isHead
            anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
            text: root.folded.indexOf(row.modelData.text) >= 0 ? TodoStyle.foldClosed : TodoStyle.foldOpen
            color: row.fg
            font { family: TodoStyle.fontIcon; pointSize: TodoStyle.sizeIcon }
          }
          Text {
            id: box
            visible: row.isItem
            anchors {
              left: parent.left
              leftMargin: TodoStyle.rowInset + (row.modelData.depth ?? 0) * TodoStyle.indentStep
              verticalCenter: parent.verticalCenter
            }
            text: row.isIssue ? (row.done ? TodoStyle.issueClosedGlyph : row.modelData.sub ? TodoStyle.subIssueGlyph : TodoStyle.issueGlyph)
              : row.done ? TodoStyle.checkOn : row.active ? TodoStyle.checkActive : TodoStyle.checkOff
            color: row.deleting ? TodoStyle.delText
              : row.done ? (row.focused ? TodoStyle.boxOnFocus : TodoStyle.boxOn)
              : row.active ? (row.focused ? TodoStyle.boxActiveFocus : TodoStyle.boxActive)
              : (row.focused ? TodoStyle.boxOffFocus : TodoStyle.boxOff)
            font { family: TodoStyle.fontIcon; pointSize: TodoStyle.sizeIcon }
          }
          Text {
            id: label
            anchors {
              left: row.isItem ? box.right : row.isHead ? fold.right : parent.left
              leftMargin: row.isItem ? 10 : (row.isHead ? 6 : 24)
              right: linkMark.visible ? linkMark.left : chips.visible ? chips.left : tail.visible ? tail.left : parent.right
              rightMargin: TodoStyle.rowInset
              verticalCenter: parent.verticalCenter
            }
            // rich text cannot elide, the font is monospace so the title is cut by length
            readonly property string prefix: row.isIssue ? "#" + row.modelData.issue + " " : ""
            readonly property string title: !row.isItem ? "" : TodoStyle.clip(row.modelData.title,
              Math.floor(width / rowFm.advanceWidth("M")) - prefix.length - row.progress.length - (row.hl ? 2 : 0))
            text: !row.isItem ? row.modelData.text
              : prefix + (row.hl ? TodoStyle.highlight(title) : title) + row.progress
            textFormat: row.hl ? Text.RichText : Text.PlainText
            wrapMode: Text.NoWrap
            elide: Text.ElideRight
            clip: true
            color: row.fg
            font {
              family: row.isHead ? TodoStyle.fontHead : TodoStyle.fontMain
              pointSize: row.isHead ? TodoStyle.sizeHead : row.isItem ? TodoStyle.sizeItem : TodoStyle.sizeNote
              bold: row.isHead ? TodoStyle.boldHead : row.isItem ? TodoStyle.boldItem : TodoStyle.boldNote
              italic: !row.isHead && !row.isItem && TodoStyle.italicNote
              capitalization: row.isHead ? TodoStyle.headCaps : Font.MixedCase
              strikeout: row.done && TodoStyle.doneStrike
            }
          }
          // link indicator, right after the task text (left of the tags)
          Text {
            id: linkMark
            visible: row.hasLink
            anchors {
              right: chips.visible ? chips.left : parent.right
              rightMargin: chips.visible ? 8 : TodoStyle.rowInset
              verticalCenter: parent.verticalCenter
            }
            text: TodoStyle.linkGlyph
            color: row.fg
            font { family: TodoStyle.fontIcon; pointSize: TodoStyle.sizeLink }
          }
          Text {
            id: tail
            visible: text !== ""
            anchors { right: parent.right; rightMargin: TodoStyle.rowInset; verticalCenter: parent.verticalCenter }
            text: row.isHead && row.modelData.total > 0
              ? (row.modelData.repo ? TodoStyle.repoGlyph + "  " : "") + row.modelData.count + "/" + row.modelData.total : ""
            color: row.deleting ? TodoStyle.delText : TodoStyle.headCount
            font { family: row.modelData.repo ? TodoStyle.fontIcon : TodoStyle.fontMain; pointSize: TodoStyle.sizeTag; bold: true }
          }
          Row {
            id: chips
            visible: row.isItem && row.modelData.tags.length > 0
            anchors { right: parent.right; rightMargin: TodoStyle.rowInset; verticalCenter: parent.verticalCenter }
            spacing: TodoStyle.tagGap
            Repeater {
              model: row.isItem ? row.modelData.tags : []
              delegate: TagChip {
                required property string modelData
                text: TodoStyle.tagSymbol + modelData
                maxW: 160
                bg: row.deleting ? TodoStyle.delChipBg : TodoStyle.tagBg(modelData)
                fg: row.deleting ? TodoStyle.delChipText : TodoStyle.textOn(bg)
              }
            }
          }
          MouseArea {
            id: rowArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              root.cur = row.index
              root.curLine = row.modelData.line
              if (row.isHead) root.toggleFold(row.modelData.text)
            }
            onDoubleClicked: if (!row.isHead) root.toggle()
          }
        }
      }

      // board view
      ListView {
        id: colView
        visible: root.board
        opacity: root.bodyFade
        width: parent.width
        height: root.boardH - TodoStyle.pad * 2 - tabs.implicitHeight - TodoStyle.sectionGap
        orientation: ListView.Horizontal
        model: Todo.colDefs.length
        spacing: TodoStyle.gap
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        delegate: Item {
          id: colItem
          required property int index
          readonly property var modelData: root.cols[index]
          width: root.colW
          height: colView.height

          Rectangle {
            id: colHead
            readonly property bool focused: colItem.index === root.bc
            readonly property bool hovered: colArea.containsMouse
            width: parent.width
            height: colName.implicitHeight + TodoStyle.colHeadPadY * 2
            radius: TodoStyle.cardRadius
            color: focused ? (hovered ? TodoStyle.colHeadBgFocusHover : TodoStyle.colHeadBgFocus)
              : (hovered ? TodoStyle.colHeadBgHover : TodoStyle.colHeadBg)
            Behavior on color { ColorAnimation { duration: TodoStyle.hoverMs } }
            Text {
              id: colName
              anchors { left: parent.left; leftMargin: TodoStyle.colHeadPadX; verticalCenter: parent.verticalCenter }
              text: colItem.modelData.name
              color: colHead.focused ? TodoStyle.colHeadFocus : TodoStyle.colHead
              font {
                family: TodoStyle.fontHead; pointSize: TodoStyle.sizeColHead
                bold: TodoStyle.boldHead; capitalization: TodoStyle.colHeadCaps
              }
            }
            Text {
              anchors { right: parent.right; rightMargin: TodoStyle.colHeadPadX; verticalCenter: parent.verticalCenter }
              text: colItem.modelData.cards.length
              color: TodoStyle.headCount
              font { family: TodoStyle.fontHead; pointSize: TodoStyle.sizeCount; bold: TodoStyle.boldHead }
            }
            MouseArea {
              id: colArea
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: root.moveCol(colItem.index - root.bc)
            }
          }
          ListView {
            id: cardList
            anchors { top: colHead.bottom; topMargin: 10; bottom: parent.bottom; left: parent.left; right: parent.right }
            model: colItem.modelData.cards
            spacing: TodoStyle.rowGap
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            delegate: Rectangle {
              id: card
              required property var modelData
              required property int index
              readonly property bool focused: colItem.index === root.bc && index === root.br
              readonly property bool deleting: focused && root.pending === "d"
              readonly property bool done: modelData.state === "done"
              readonly property bool doing: modelData.state === "active"
              readonly property bool hasSub: modelData.section !== "" || modelData.tags.length > 0
              readonly property bool hasLink: modelData.issue === undefined && (modelData.link ?? "") !== ""
              readonly property bool hl: TodoStyle.highlightKeywords && !deleting

              readonly property bool isIssue: modelData.issue !== undefined
              readonly property int inset: (modelData.depth ?? 0) * TodoStyle.cardIndent
              width: cardList.width
              height: cardText.implicitHeight + sub.implicitHeight + TodoStyle.cardPad * 2 + (hasSub ? 2 : 0)
              radius: TodoStyle.cardRadius
              color: deleting ? TodoStyle.delBg
                : isMarked ? (focused ? TodoStyle.pickedFocusBg : TodoStyle.pickedBg)
                : done ? (focused ? TodoStyle.cardDoneBgFocus : TodoStyle.cardDoneBg)
                : doing ? (focused ? TodoStyle.cardDoingBgFocus : TodoStyle.cardDoingBg)
                : (focused ? TodoStyle.cardBgFocus : TodoStyle.cardBg)
              Behavior on color { ColorAnimation { duration: TodoStyle.hoverMs } }
              // focus is a bg change now, so the border follows the bg
              readonly property bool isMarked: root.marked.indexOf(modelData.line) >= 0
              border {
                width: TodoStyle.borderW
                color: deleting ? TodoStyle.delBorder : focused || isMarked ? card.color
                  : done ? TodoStyle.cardDoneBorder : doing ? TodoStyle.cardDoingBorder : TodoStyle.cardBorder
              }

              Text {
                id: cardText
                x: TodoStyle.cardPad + card.inset; y: TodoStyle.cardPad - 2
                width: parent.width - TodoStyle.cardPad * 2 - card.inset - (card.hasLink ? cardLink.implicitWidth + 6 : 0)
                text: (card.hl ? TodoStyle.highlight(card.modelData.title) : card.modelData.title)
                  + (card.modelData.subTotal > 0 ? "  " + card.modelData.subDone + "/" + card.modelData.subTotal : "")
                textFormat: card.hl ? Text.RichText : Text.PlainText
                wrapMode: Text.Wrap
                color: card.deleting ? TodoStyle.delText
                  : card.isMarked ? TodoStyle.pickedFg
                  : card.done ? (card.focused ? TodoStyle.cardDoneTextFocus : TodoStyle.cardDoneText)
                  : card.doing ? (card.focused ? TodoStyle.cardDoingTextFocus : TodoStyle.cardDoingText)
                  : (card.focused ? TodoStyle.cardTextFocus : TodoStyle.cardText)
                font {
                  family: TodoStyle.fontMain; pointSize: TodoStyle.sizeCard
                  bold: TodoStyle.boldCard; strikeout: card.done && TodoStyle.doneStrike
                }
              }
              // link indicator, top right of the card
              Text {
                id: cardLink
                visible: card.hasLink
                anchors { right: parent.right; rightMargin: TodoStyle.cardPad; top: parent.top; topMargin: TodoStyle.cardPad - 2 }
                text: TodoStyle.linkGlyph
                color: cardText.color
                font { family: TodoStyle.fontIcon; pointSize: TodoStyle.sizeLink }
              }
              Flow {
                id: sub
                x: TodoStyle.cardPad + card.inset; y: cardText.y + cardText.implicitHeight + 4
                width: parent.width - TodoStyle.cardPad * 2 - card.inset
                spacing: TodoStyle.tagGap
                TagChip {
                  visible: card.isIssue
                  text: "#" + card.modelData.issue
                  glyph: card.done ? TodoStyle.issueClosedGlyph : card.modelData.sub ? TodoStyle.subIssueGlyph : TodoStyle.issueGlyph
                  bg: card.deleting ? TodoStyle.delChipBg : TodoStyle.issueChipBg
                  fg: card.deleting ? TodoStyle.delChipText : TodoStyle.textOn(bg)
                }
                TagChip {
                  visible: card.modelData.section !== ""
                  text: card.modelData.section
                  glyph: Feed.repoTitles[card.modelData.section] ? TodoStyle.repoGlyph : TodoStyle.titleGlyph
                  caps: TodoStyle.titleCaps
                  maxW: sub.width
                  bg: card.deleting ? TodoStyle.delChipBg : TodoStyle.titleBg(card.modelData.section)
                  fg: card.deleting ? TodoStyle.delChipText : TodoStyle.textOn(bg)
                }
                Repeater {
                  model: card.modelData.tags
                  delegate: TagChip {
                    required property string modelData
                    text: TodoStyle.tagSymbol + modelData
                    caps: TodoStyle.boardTagCaps
                    bg: card.deleting ? TodoStyle.delChipBg : TodoStyle.tagBg(modelData)
                    fg: card.deleting ? TodoStyle.delChipText : TodoStyle.textOn(bg)
                  }
                }
              }
              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                  root.bc = colItem.index; root.br = card.index; root.curLine = card.modelData.line
                  root.showDetail(card.modelData.line)
                }
              }
            }

            Connections {
              target: root
              function onBrChanged(): void {
                if (colItem.index === root.bc) cardList.positionViewAtIndex(root.br, ListView.Contain)
              }
              function onFocusMoved(): void {
                Qt.callLater(() => {
                  if (colItem.index === root.bc) cardList.positionViewAtIndex(root.br, ListView.Contain)
                })
              }
            }
          }
        }
      }

      Text {
        visible: root.board ? false : root.rows.length === 0
        opacity: root.bodyFade
        text: root.view === "notes" ? "No notes. Press a, type: # Title" : "Empty. Press a, type: # Title"
        color: TodoStyle.emptyText
        font { family: TodoStyle.fontMain; pointSize: TodoStyle.sizeEmpty; bold: true }
      }

      // input line, only in insert modes
      Rectangle {
        visible: root.mode !== "normal"
        width: parent.width
        height: TodoStyle.inputH
        radius: TodoStyle.inputRadius
        color: TodoStyle.inputBg
        border { width: TodoStyle.borderW; color: TodoStyle.inputBorder }

        TextInput {
          id: input
          anchors { fill: parent; leftMargin: TodoStyle.rowInset; rightMargin: TodoStyle.rowInset }
          verticalAlignment: TextInput.AlignVCenter
          color: TodoStyle.inputText
          clip: true
          font { family: TodoStyle.fontMain; pointSize: TodoStyle.sizeInput; bold: TodoStyle.boldInput }

          FontMetrics { id: fm; font: input.font }
          // block caret like the launcher (TextInput already shows the I-beam mouse cursor)
          cursorDelegate: Rectangle {
            width: fm.advanceWidth("M")
            color: TodoStyle.caretColor
            opacity: TodoStyle.caretOpacity
          }

          onTextChanged: if (root.mode === "search") root.jumpSearch(text)

          Keys.onPressed: e => {
            const enter = e.key === Qt.Key_Return || e.key === Qt.Key_Enter
            const esc = e.key === Qt.Key_Escape
            const ctrlC = (e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_C
            if (root.mode === "search") {
              if (enter) root.endSearch(true)
              else if (esc || ctrlC) root.endSearch(false)
              else return
            }
            else if (enter) root.finish(true, true)
            else if (esc) root.finish(root.mode !== "repo", false)
            else if (ctrlC) root.finish(false, false)
            else return
            e.accepted = true
          }
        }
        Text {
          anchors.fill: input
          verticalAlignment: Text.AlignVCenter
          visible: TodoStyle.showPlaceholder && input.text === ""
          text: root.mode === "search" ? "search"
            : root.mode === "link" ? "https://   empty removes the link"
            : root.mode === "repo" ? "name, owner/name or GitHub URL"
            : root.board ? "card   #tag"
            : root.view === "notes" ? "note   # new title"
            : "task   > note   # new title"
          color: TodoStyle.inputHint
          font: input.font
        }
      }

      // footer: status, pending key, mode, or hints (hints hide with TodoStyle.showHints)
      Text {
        visible: root.footerText !== ""
        width: parent.width
        elide: Text.ElideRight
        font { family: TodoStyle.fontFooter; pointSize: TodoStyle.sizeFooter }
        color: root.status !== "" ? TodoStyle.footerError : TodoStyle.footerText
        text: root.footerText
      }
    }
  }

  Rectangle {
    id: detailPane
    parent: panel
    visible: root.detail !== null
    width: Math.round(root.boardW * 0.38)
    x: root.bc < root.cols.length / 2 ? panel.width - width - TodoStyle.pad : TodoStyle.pad
    y: col.y + colView.y
    height: colView.height
    border { width: 2; color: TodoStyle.panelTop }
    gradient: Gradient {
      GradientStop { position: 0.0; color: TodoStyle.panelBottom }
      GradientStop { position: 1.0; color: TodoStyle.panelTop }
    }
    MouseArea { anchors.fill: parent }

    Flickable {
      id: detailFlick
      anchors { fill: parent; margins: TodoStyle.pad }
      contentHeight: detailCol.implicitHeight
      clip: true
      boundsBehavior: Flickable.StopAtBounds

      Column {
        id: detailCol
        width: detailFlick.width
        spacing: TodoStyle.sectionGap
        Text {
          width: parent.width
          text: root.detail?.title ?? ""
          textFormat: Text.PlainText
          wrapMode: Text.Wrap
          color: TodoStyle.detailFg
          font { family: TodoStyle.fontMain; pointSize: TodoStyle.sizeCard; bold: true }
        }
        Flow {
          width: parent.width
          spacing: TodoStyle.tagGap
          Repeater {
            model: {
              const d = root.detail
              if (!d) return []
              const out = [{ glyph: Feed.repoTitles[d.section] ? TodoStyle.repoGlyph : TodoStyle.titleGlyph, text: d.section }]
              if (d.issue !== undefined) out.push({ glyph: d.done ? TodoStyle.issueClosedGlyph : d.sub ? TodoStyle.subIssueGlyph : TodoStyle.issueGlyph, text: "#" + d.issue })
              if (d.subTotal > 0) out.push({ glyph: TodoStyle.progressGlyph, text: d.subDone + "/" + d.subTotal })
              if (d.comments > 0) out.push({ glyph: TodoStyle.commentGlyph, text: String(d.comments) })
              if (d.milestone) out.push({ glyph: TodoStyle.milestoneGlyph, text: d.milestone })
              for (const a of d.assignees ?? []) out.push({ glyph: TodoStyle.assigneeGlyph, text: a })
              for (const t of d.tags) out.push({ glyph: "", text: TodoStyle.tagSymbol + t })
              return out.filter(c => c.text !== "")
            }
            delegate: TagChip {
              required property var modelData
              text: modelData.text
              glyph: modelData.glyph
              maxW: detailCol.width
              bg: TodoStyle.issueChipBg
              fg: TodoStyle.textOn(bg)
            }
          }
        }
        // plain text: markdown would download images from issue bodies
        Text {
          width: parent.width
          text: root.detailBody === "" ? "No details" : root.detailBody
          textFormat: Text.PlainText
          wrapMode: Text.Wrap
          color: TodoStyle.detailFg
          font { family: TodoStyle.fontMain; pointSize: TodoStyle.sizeNote }
        }
      }
    }
  }

  OpenFx { id: openFx; target: panel; origin: Item.Center; duration: 150; name: "todo" }
}
