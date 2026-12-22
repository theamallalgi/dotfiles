pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: todo

  readonly property string path: "/home/amal/Documents/Developer/workbench/lancelot.md"
  readonly property var editCmd: ["kitty", "-e", "nvim"]
  readonly property var openCmd: ["xdg-open"]                  // gx on a task with a link

  // The three task states. They are colors, never tags: [ ] normal, [-] active, [x] done.
  // Each state is one board column, rename the columns here.
  readonly property var colDefs: [
    { name: "backlog", state: "normal" },
    { name: "active", state: "active" },
    { name: "done", state: "done" }
  ]
  readonly property var marks: ({ normal: " ", active: "-", done: "x" })
  readonly property string notesMark: " <!-- notes -->"
  readonly property string archMark: " <!-- archived -->"

  readonly property var headRe: /^(#{1,6})\s+(.*)$/
  readonly property var itemRe: /^(\s*)[-*]\s+\[([ xX-])\]\s+(.*)$/
  readonly property var tagRe: /(^|\s)#([A-Za-z][\w-]*)/
  readonly property var colRe: /^<!--\s*columns:\s*(.*?)\s*-->$/      // old files only, the line is skipped
  readonly property var markRe: /\s*<!--\s*notes\s*-->\s*$/           // marks a title as a notes title
  readonly property var archRe: /\s*<!--\s*archived\s*-->\s*$/        // hides a title (all of it) or a task (and what is nested under it)
  readonly property var linkRe: /\s*<!--\s*link:\s*(.*?)\s*-->\s*$/   // one link per task, kept at the end of its line

  property var lines: []
  property var past: []
  property var future: []
  property double wrote: 0
  signal changed(int focusLine)

  readonly property var doc: parse(lines)
  readonly property var listRows: doc.list
  readonly property var noteRows: doc.notes
  readonly property var columns: buildColumns(doc.items)
  readonly property int openCount: doc.items.filter(i => i.state !== "done").length
  readonly property var issues: GitHub.issues          // also loads the GitHub singleton

  // ---------- parsing ----------
  function allTags(s: string): var {
    const out = []
    const re = new RegExp(tagRe.source, "g")
    let m
    while ((m = re.exec(s)) !== null) out.push(m[2])
    return out
  }

  function stateOf(c: string): string { return c === " " ? "normal" : c === "-" ? "active" : "done" }
  function indentOf(s: string): int { return /^\s*/.exec(s)[0].length }

  // "github.com/x" -> "https://github.com/x", anything with a scheme stays as typed
  function linkUrl(s: string): string {
    return /^([a-z][a-z0-9+.-]*:\/\/|mailto:)/i.test(s) ? s : "https://" + s
  }

  function mkSec(line: int): var {
    return { line: line, rows: [], items: [], total: 0, notes: 0, hidden: 0, head: null, marked: false }
  }

  function parse(src: var): var {
    const secs = [mkSec(-1)]
    let sec = secs[0]
    let skipHead = false      // inside an archived title
    let skipInd = -1          // >= 0: inside an archived task, deeper lines belong to it
    for (let i = 0; i < src.length; i++) {
      const s = src[i]
      let m
      if (s.trim() === "" || colRe.test(s)) continue
      const arch = archRe.test(s)
      if ((m = headRe.exec(s))) {
        skipInd = -1
        skipHead = arch
        if (arch) continue
        sec = mkSec(i)
        sec.marked = markRe.test(m[2])
        sec.head = { kind: "head", line: i, text: m[2].replace(markRe, "").trim(), count: 0, total: 0, ind: 0 }
        sec.rows.push(sec.head)
        secs.push(sec)
        continue
      }
      if (skipHead) continue
      if (skipInd >= 0) {
        if (indentOf(s) > skipInd) continue
        skipInd = -1
      }
      if (arch) {
        skipInd = indentOf(s)
        if (itemRe.test(s)) sec.hidden++
        continue
      }
      if ((m = itemRe.exec(s))) {
        const st = stateOf(m[2])
        const lk = linkRe.exec(m[3])
        const body = m[3].replace(linkRe, "")
        const title = body.replace(new RegExp(tagRe.source, "g"), "").replace(/\s{2,}/g, " ").trim()
        const it = { kind: "item", line: i, text: body, title: title || body, tags: allTags(body),
          link: lk ? lk[1] : "",
          state: st, done: st === "done", ind: m[1].length, depth: Math.min(m[1].length >> 1, 3),
          section: sec.head ? sec.head.text : "" }
        sec.rows.push(it)
        sec.items.push(it)
        sec.total++
        if (sec.head) { sec.head.total++; if (st === "done") sec.head.count++ }
      } else {
        sec.rows.push({ kind: "note", line: i, text: s.replace(/^\s*>\s?/, "").trim(), ind: indentOf(s) })
        sec.notes++
      }
    }
    const list = []
    const notes = []
    const items = []
    for (const sc of secs) {
      // a title is a notes title when marked, or (old files) when it holds notes and no tasks
      const isNotes = sc.line >= 0 && (sc.marked || (sc.total === 0 && sc.hidden === 0 && sc.notes > 0))
      // file order, a done task stays where it is
      for (const r of sc.rows) (isNotes ? notes : list).push(r)
      if (!isNotes) for (const it of sc.items) items.push(it)
    }
    return { list: list, notes: notes, items: items }
  }

  function buildColumns(items: var): var {
    return colDefs.map(d => ({ name: d.name, state: d.state, cards: items.filter(it => it.state === d.state) }))
  }

  // ---------- pure edits: each returns { n: newLines, f: lineToFocus } or null ----------
  function sectionOf(src: var, line: int): int {
    for (let i = line; i >= 0; i--) if (headRe.test(src[i])) return i
    return -1
  }

  // last line owned by a title (whole section) or a task (its indented notes)
  function blockEnd(src: var, line: int): int {
    const head = headRe.test(src[line])
    if (!head && !itemRe.test(src[line])) return line
    let end = line
    for (let i = line + 1; i < src.length; i++) {
      const s = src[i]
      if (s.trim() === "") continue
      if (headRe.test(s)) break
      if (!head && (itemRe.test(s) || !/^\s/.test(s))) break
      end = i
    }
    return end
  }

  // last line of a task and everything nested under it (sub tasks and notes)
  function subEnd(src: var, line: int): int {
    const ind = indentOf(src[line])
    let end = line
    for (let i = line + 1; i < src.length; i++) {
      const s = src[i]
      if (s.trim() === "") continue
      if (headRe.test(s) || indentOf(s) <= ind) break
      end = i
    }
    return end
  }

  // first line of a section body, h = -1 is the part before the first title
  function secTop(src: var, h: int): int {
    if (h >= 0) return h + 1
    let i = 0
    while (i < src.length && (src[i].trim() === "" || colRe.test(src[i]))) i++
    return i
  }

  function implicitEnd(src: var): int {
    let e = src.findIndex(s => headRe.test(s))
    if (e < 0) e = src.length
    while (e > 0 && src[e - 1].trim() === "") e--
    return e
  }

  function ensureHead(src: var, title: string, notes: bool): var {
    const n = src.slice()
    if (n.length && n[n.length - 1].trim() !== "") n.push("")
    n.push("# " + title + (notes ? notesMark : ""))
    return n
  }

  function headFor(src: var, title: string, notes: bool): var {
    for (let i = 0; i < src.length; i++) {
      const m = headRe.exec(src[i])
      if (m && m[2].replace(markRe, "").trim() === title) return { n: src, h: i }
    }
    const n = ensureHead(src, title, notes)
    return { n: n, h: n.length - 1 }
  }

  // swaps only the checkbox char, tags and everything else stay as they are.
  // a task that becomes done also moves to the end of its siblings
  function opState(src: var, line: int, st: string): var {
    const m = itemRe.exec(src[line])
    if (!m || stateOf(m[2]) === st) return null
    const n = src.slice()
    n[line] = n[line].replace(/\[[ xX-]\]/, "[" + marks[st] + "]")
    return st === "done" ? moveToEnd(n, line) : { n: n, f: line }
  }

  // last line of the last task that shares the indent (and parent) of the task at line, with its sub tasks
  function groupEnd(src: var, line: int): int {
    const ind = indentOf(src[line])
    let end = subEnd(src, line)
    for (let i = end + 1; i < src.length; i++) {
      const s = src[i]
      if (s.trim() === "") continue
      if (headRe.test(s) || indentOf(s) < ind) break
      if (indentOf(s) === ind && itemRe.test(s)) end = subEnd(src, i)
    }
    return end
  }

  // a task (with everything nested under it) goes behind its last sibling, f is where it lands
  function moveToEnd(src: var, line: int): var {
    const a = subEnd(src, line)
    const e = groupEnd(src, line)
    if (e <= a) return { n: src, f: line }
    const n = src.slice(0, line).concat(src.slice(a + 1, e + 1), src.slice(line, a + 1), src.slice(e + 1))
    return { n: n, f: line + e - a }
  }

  function opRemove(src: var, line: int): var {
    const n = src.slice()
    n.splice(line, blockEnd(src, line) - line + 1)
    return { n: n, f: line }
  }

  // keeps the "# ", "- [ ] " or "> " prefix (and the notes mark on titles, the link on tasks), replaces only the text
  function opEdit(src: var, line: int, text: string): var {
    if (line < 0) return null
    const isItem = itemRe.test(src[line])
    const lk = isItem ? linkRe.exec(src[line]) : null
    let t = text.trim()
    if (isItem) t = t.replace(linkRe, "").trim()
    if (t === "") return null
    const pre = /^(#{1,6}\s+|\s*[-*]\s+\[[ xX-]\]\s+|\s*>\s?|\s*)/.exec(src[line])[1]
    const mark = headRe.test(src[line]) && markRe.test(src[line]) ? notesMark : ""
    const tail = lk && lk[1] !== "" ? " <!-- link: " + lk[1] + " -->" : ""
    const n = src.slice()
    n[line] = pre + t.replace(markRe, "") + mark + tail
    return { n: n, f: line }
  }

  // sets, replaces or (empty url) removes the link of a task
  function opLink(src: var, line: int, url: string): var {
    if (line < 0 || !itemRe.test(src[line] ?? "")) return null
    const u = url.trim().replace(/\s+/g, "")
    if (u.indexOf("-->") >= 0) return null
    const base = src[line].replace(linkRe, "")
    const next = u === "" ? base : base + " <!-- link: " + u + " -->"
    if (next === src[line]) return null
    const n = src.slice()
    n[line] = next
    return { n: n, f: line }
  }

  // true when the title at h is shown in the notes tab (same rule as parse)
  function isNotesSec(src: var, h: int): bool {
    return parse(src.slice(h, blockEnd(src, h) + 1)).notes.length > 0
  }

  // swaps two blocks [first, last], whatever sits between them stays in place
  function swapBlocks(src: var, own: var, other: var, d: int): var {
    const a = d < 0 ? other : own
    const b = d < 0 ? own : other
    const n = src.slice(0, a[0]).concat(src.slice(b[0], b[1] + 1), src.slice(a[1] + 1, b[0]),
      src.slice(a[0], a[1] + 1), src.slice(b[1] + 1))
    return { n: n, f: d < 0 ? a[0] : a[0] + b[1] - a[1] }
  }

  // a whole title (with all its contents) jumps over the nearest visible title of the same tab
  function shiftTitle(src: var, line: int, d: int): var {
    const kind = isNotesSec(src, line)
    let sib = -1
    for (let i = d < 0 ? line - 1 : blockEnd(src, line) + 1; i >= 0 && i < src.length; i += d)
      if (headRe.test(src[i]) && !archRe.test(src[i]) && isNotesSec(src, i) === kind) { sib = i; break }
    if (sib < 0) return null
    return swapBlocks(src, [line, blockEnd(src, line)], [sib, blockEnd(src, sib)], d)
  }

  // swaps a row (with everything under it) with the nearest sibling above or below.
  // titles move whole, notes swap with any row of the same indent, archived rows are skipped.
  // strict: a task must meet a sibling with the same state (board), otherwise any task (list)
  function opShift(src: var, line: int, d: int, strict: bool): var {
    if (headRe.test(src[line])) return shiftTitle(src, line, d)
    const me = itemRe.exec(src[line])
    const ind = indentOf(src[line])
    const mine = me ? stateOf(me[2]) : ""
    let sib = -1
    for (let i = d < 0 ? line - 1 : subEnd(src, line) + 1; i >= 0 && i < src.length; i += d) {
      const s = src[i]
      if (s.trim() === "") continue
      if (headRe.test(s) || indentOf(s) < ind) break
      if (indentOf(s) !== ind || archRe.test(s)) continue
      if (!me) { sib = i; break }
      const m = itemRe.exec(s)
      if (!m) continue
      if (!strict || stateOf(m[2]) === mine) { sib = i; break }
    }
    if (sib < 0) return null
    return swapBlocks(src, [line, subEnd(src, line)], [sib, subEnd(src, sib)], d)
  }

  // hides a row: a title takes everything under it along, a task takes its sub tasks and notes
  function opArchive(src: var, line: int): var {
    const s = src[line]
    if (s === undefined || s.trim() === "" || archRe.test(s)) return null
    const n = src.slice()
    n[line] = s.replace(/\s+$/, "") + archMark
    return { n: n, f: line }
  }

  // o.at: "top" / "end" of the section, "below" / "above" the selected row
  // o.view: "list" | "board" | "notes", o.state: state of a new task
  function opAdd(src: var, sel: int, input: string, o: var): var {
    const t = input.trim()
    if (t === "") return null
    const inNotes = o.view === "notes"
    if (/^#{1,6}\s+/.test(t)) {
      const h = ensureHead(src, t.replace(/^#+\s+/, ""), inNotes)
      return { n: h, f: h.length - 1 }
    }
    const asNote = o.view !== "board" && (inNotes || t.startsWith(">"))
    const fl = sel >= 0 ? src[sel] : ""
    const lead = /^\s*/.exec(fl)[0]
    let n = src
    let h = sel >= 0 ? sectionOf(src, sel) : -1
    if (sel < 0) {
      const r = headFor(src, inNotes ? "Notes" : "Inbox", inNotes)
      n = r.n
      h = r.h
    }
    const top = h < 0 ? secTop(n, -1) : h + 1
    const end = h < 0 ? implicitEnd(n) : blockEnd(n, h) + 1
    let at = 0
    let ind = ""
    if (sel < 0) at = o.at === "end" ? end : top
    else if (o.at === "end") at = end
    else if (o.at === "top" && !asNote) at = top
    else if (headRe.test(fl)) at = top
    else if (itemRe.test(fl)) {
      if (o.at === "above") { at = sel; ind = lead }
      else { at = asNote ? blockEnd(src, sel) + 1 : subEnd(src, sel) + 1; ind = asNote ? lead + "  " : lead }
    } else {
      at = o.at === "above" ? sel : sel + 1
      ind = asNote ? lead : ""
    }
    const line = asNote ? ind + "> " + t.replace(/^>\s*/, "")
      : ind + "- [" + marks[o.state ?? "normal"] + "] " + t
    const out = n.slice()
    out.splice(at, 0, line)
    return { n: out, f: at }
  }

  // ---------- public api ----------
  function run(r: var): bool {
    if (!r) return false
    commit(r.n, r.f)
    return true
  }
  // -2: the focus stays on its position instead of following the row
  function toggle(line: int): void {
    const m = itemRe.exec(lines[line] ?? "")
    if (!m) return
    const r = opState(lines, line, stateOf(m[2]) === "done" ? "normal" : "done")
    if (r) commit(r.n, -2)
  }
  function setState(line: int, st: string): void { run(opState(lines, line, st)) }
  function shiftRow(line: int, d: int, strict: bool): bool { return run(opShift(lines, line, d, strict)) }
  function remove(line: int): void { run(opRemove(lines, line)) }
  function archive(line: int): void { run(opArchive(lines, line)) }
  function edit(line: int, text: string): void { run(opEdit(lines, line, text)) }
  function bulk(targets: var, op: string, st: string): void {
    let n = lines
    for (const line of [...targets].sort((a, b) => b - a)) {
      const r = op === "remove" ? opRemove(n, line) : op === "archive" ? opArchive(n, line) : opState(n, line, st)
      if (r) n = r.n
    }
    if (n !== lines) commit(n, -2)
  }
  function setLink(line: int, url: string): void { run(opLink(lines, line, url)) }
  function add(sel: int, input: string, o: var): void { run(opAdd(lines, sel, input, o)) }

  // ---------- storage, history ----------
  function save(): void {
    wrote = Date.now()
    file.setText(lines.join("\n") + "\n")
  }
  function commit(next: var, f: int): void {
    past = [...past.slice(-49), lines]
    future = []
    lines = next
    save()
    changed(f)
  }
  function undo(): void {
    if (past.length === 0) return
    future = [...future, lines]
    lines = past[past.length - 1]
    past = past.slice(0, -1)
    save()
    changed(-1)
  }
  function redo(): void {
    if (future.length === 0) return
    past = [...past, lines]
    lines = future[future.length - 1]
    future = future.slice(0, -1)
    save()
    changed(-1)
  }
  // external edits (nvim) land here; reloads right after our own write are ignored
  function ingest(raw: string): void {
    if (Date.now() - wrote < 600) return
    const n = raw.split("\n")
    if (n.length && n[n.length - 1] === "") n.pop()
    if (n.join("\n") === lines.join("\n")) return
    past = []
    future = []
    lines = n
    changed(-1)
  }

  FileView {
    id: file
    path: todo.path
    watchChanges: true
    onFileChanged: reload()
    onLoaded: todo.ingest(text())
    onLoadFailed: err => { if (err === FileViewError.FileNotFound) setText("# Inbox\n") }
  }
}
