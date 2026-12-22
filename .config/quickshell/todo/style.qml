pragma Singleton
import QtQuick
import Quickshell

Singleton {
  // ---------- fonts ----------
  readonly property string fontMain: "Berkeley Mono"     // tasks, notes, cards, input
  readonly property string fontHead: "Berkeley Mono"     // tabs, titles, column names
  readonly property string fontIcon: "KodeMono Nerd Font"     // checkbox glyphs
  readonly property string fontFooter: "KodeMono Nerd Font"

  readonly property int sizeTab: 13
  readonly property int sizeHead: 13
  readonly property int sizeItem: 13
  readonly property int sizeNote: 13
  readonly property int sizeTag: 12
  readonly property int sizeTagGlyph: 10                      // folder glyph on title chips
  readonly property int sizeIcon: 14
  readonly property int sizeColHead: 13
  readonly property int sizeCard: 13
  readonly property int sizeCardSub: 11
  readonly property int sizeInput: 13
  readonly property int sizeFooter: 11
  readonly property int sizeEmpty: 13
  readonly property int sizeCount: 13

  readonly property bool boldTab: true
  readonly property bool boldHead: true
  readonly property bool boldItem: true
  readonly property bool boldNote: false
  readonly property bool boldCard: true
  readonly property bool boldInput: true
  readonly property bool italicNote: false
  readonly property var headCaps: Font.AllUppercase           // Font.MixedCase to turn off
  readonly property var tabCaps: Font.AllUppercase
  readonly property var colHeadCaps: Font.AllUppercase
  readonly property var boardTagCaps: Font.AllLowercase       // #/: tags on the board, Font.MixedCase to turn off
  readonly property var titleCaps: Font.AllUppercase          // title chips on the board and in its filter

  // ---------- show / hide ----------
  readonly property bool showHints: false                      // footer key hints (mode, errors and pending keys stay)
  readonly property bool showPlaceholder: true                // hint text inside the empty input line
  readonly property bool showTabNumbers: false                 // "1 LIST 2 BOARD 3 NOTES" vs "LIST BOARD NOTES"

  // ---------- panel animation ----------
  readonly property int animMs: 90                            // size change, same as the launcher list
  readonly property int fadeMs: 140                           // body fade when the tab changes
  readonly property int hoverMs: 0                           // bg change on hover or focus

  // ---------- panel ----------
  readonly property color panelTop: "#1327a8"
  readonly property color panelBottom: "#051177"
  readonly property color panelBorder: "#1327a8"
  readonly property int panelBorderW: 3
  readonly property int panelRadius: 0

  // ---------- header (tabs, open count) ----------
  readonly property color tabActive: "#FFFFFF"               // text
  readonly property color tabInactive: "#a1acf7"
  readonly property color tabBg: "#0b1a8c"                    // pill behind each tab
  readonly property color tabBgHover: "#052a73"
  readonly property color tabBgActive: "#021a4f"
  readonly property color tabBgActiveHover: "#052a73"
  readonly property int tabPadX: 10
  readonly property int tabPadY: 4
  readonly property int tabRadius: 0
  readonly property color countText: "#767eb8"

  // ---------- list: tag titles ----------
  readonly property color headText: "#c0c9c3"
  readonly property color headTextFocus: "#ffffff"
  readonly property color headBg: "#051177"
  readonly property color headBgHover: "#0a1a8a"
  readonly property color headBgFocus: "#162cb5"              // replaces the focus border on titles
  readonly property color headBorder: "transparent"
  readonly property color headCount: "#767eb8"                // the 2/5 on the right

  // ---------- list: tasks ----------
  readonly property color itemBg: "#021a4f"
  readonly property color itemBorder: "#021a4f"
  readonly property color itemText: "#abb2bf"
  readonly property color itemBgFocus: "#011031"              // focused task
  readonly property color itemTextFocus: "#ffffff"
  readonly property color itemTags: "#5c6370"                 // #tags on the right
  readonly property color boxOff: "#5c6370"                   // unchecked glyph
  readonly property color boxOffFocus: "#dfe6ff"
  readonly property string checkOff: "\udb80\udd30"
  readonly property string checkOn: "\udb80\udd34"
  readonly property string checkActive: "\uf192"       // same glyph as unchecked, the color tells it apart
  readonly property string foldOpen: "\uf441"                 // arrow on titles, expanded
  readonly property string foldClosed: "\uf4c5"               // arrow on titles, folded

  // ---------- list: done tasks ----------
  readonly property color doneBg: "#8E9A58"
  readonly property color doneBorder: "#8E9A58"
  readonly property color doneText: "#1A1D10"
  readonly property color doneBgFocus: "#bdd171"              // focused done task
  readonly property color doneTextFocus: "#0d0f07"
  readonly property color boxOn: "#1A1D10"
  readonly property color boxOnFocus: "#0d0f07"
  readonly property bool doneStrike: false

  // ---------- list: active tasks (in progress) ----------
  readonly property color activeBg: "#C58B2A"
  readonly property color activeBorder: "#C58B2A"
  readonly property color activeText: "#1F1500"
  readonly property color activeBgFocus: "#ffbe45"            // focused active task
  readonly property color activeTextFocus: "#150e00"
  readonly property color boxActive: "#1F1500"
  readonly property color boxActiveFocus: "#150e00"

  // ---------- notes ----------
  readonly property color noteText: "#c0c9c3"
  readonly property color noteTextFocus: "#ffffff"
  readonly property color noteBg: "#021a4f"
  readonly property color noteBgFocus: "#011031"              // focused note
  readonly property color noteBorder: "transparent"

  // ---------- focus ----------
  readonly property color focusBorder: "#021a4f"
  readonly property int borderW: 0

  // ---------- delete state (after pressing d, waiting for the second d) ----------
  readonly property color delBg: "#D21F1F"
  readonly property color delBorder: "#D21F1F"
  readonly property color delText: "#310707"

  // ---------- board ----------
  readonly property color colHead: "#c0c9c3"                  // column title text
  readonly property color colHeadFocus: "#ffffff"
  readonly property color colHeadBg: "#0b1a8c"                // column title bg
  readonly property color colHeadBgHover: "#1a2fb8"
  readonly property color colHeadBgFocus: "#021a4f"
  readonly property color colHeadBgFocusHover: "#052a73"
  readonly property int colHeadPadX: 10
  readonly property int colHeadPadY: 4
  readonly property color cardBg: "#021a4f"
  readonly property color cardBorder: "#021a4f"
  readonly property color cardText: "#abb2bf"
  readonly property color cardBgFocus: "#011031"              // focused card, normal
  readonly property color cardTextFocus: "#ffffff"
  readonly property color cardSub: "#c0c9c3"                  // section name under the card title
  readonly property color cardSubBg: "#0b2f8f"
  readonly property color cardDoneBg: "#8E9A58"
  readonly property color cardDoneBorder: "#8E9A58"
  readonly property color cardDoneText: "#1A1D10"
  readonly property color cardDoneBgFocus: "#bdd171"          // focused card, done
  readonly property color cardDoneTextFocus: "#0d0f07"
  // the active (in progress) cards, same look as active tasks in the list
  readonly property color cardDoingBg: "#C58B2A"
  readonly property color cardDoingBorder: "#C58B2A"
  readonly property color cardDoingText: "#1F1500"
  readonly property color cardDoingBgFocus: "#ffbe45"         // focused card, doing
  readonly property color cardDoingTextFocus: "#150e00"

  // ---------- tags ----------
  // Any #word is a tag (a label, never a state: normal, active and done are colors).
  // Give one a color here, the text color is picked for you, for example:  work: "#2b7fb8"
  // Tags not listed get a stable color from tagPalette, so custom tags just work.
  readonly property var tagColors: ({
  })
  readonly property color filterAllBg: "#5a6585"              // the "all" chip in the board filter
  readonly property var tagPalette: ["#1f7a6d", "#a8456b", "#6c4bb8", "#2b7fb8", "#b8581f", "#6b8f2a", "#9a3d3d", "#3d6e9a"]
  readonly property color tagTextDark: "#101010"
  readonly property color tagTextLight: "#f2f4ff"
  readonly property color delChipBg: "#9c1818"
  readonly property color delChipText: "#ffdede"
  readonly property int tagPadX: 6
  readonly property int tagPadY: 1
  readonly property int tagRadius: 0
  readonly property int tagGap: 4
  readonly property string tagSymbol: "#"                    // shown before a tag (the file still uses #)
  readonly property string titleGlyph: "\udb81\udcce"               // folder glyph in front of a title chip
  readonly property int tagGlyphGap: 4                        // glyph to text
  // title chips are color coded too, same idea as tags: pin one by name or let titlePalette pick
  readonly property var titleColors: ({ })
  readonly property var titlePalette: ["#8a6fd1", "#c25a3a", "#2f8f9d", "#c0617a", "#c9892b", "#4f9a5a", "#4a82c4", "#9a9a2f"]

  function tagBg(name: string): var {
    const k = name.toLowerCase()
    if (tagColors[k] !== undefined) return tagColors[k]
    let h = 0
    for (let i = 0; i < k.length; i++) h = (h * 31 + k.charCodeAt(i)) >>> 0
    return tagPalette[h % tagPalette.length]
  }
  function titleBg(name: string): var {
    const k = name.toLowerCase()
    if (titleColors[k] !== undefined) return titleColors[k]
    let h = 0
    for (let i = 0; i < k.length; i++) h = (h * 31 + k.charCodeAt(i)) >>> 0
    return titlePalette[h % titlePalette.length]
  }
  function textOn(bg: var): var {
    const c = Qt.color(bg)
    return (0.299 * c.r + 0.587 * c.g + 0.114 * c.b) > 0.55 ? tagTextDark : tagTextLight
  }

  // ---------- links ----------
  readonly property string linkGlyph: "\uf484"          // end of a task (card: top right) that has a link
  readonly property int sizeLink: 11

  // ---------- keyword highlight ----------
  // Tasks only (list and board). The keyword turns into a small chip: dark bg, colored text,
  // so it stays readable on normal, active and done rows alike.
  readonly property bool highlightKeywords: true              // false to turn it off
  readonly property color keywordBg: "#0d1117"
  // conventional commit prefix at the start of a task: feat: fix(ui): feat!: ... (any case)
  readonly property var commitColors: ({
    feat: "#8fbf6a", fix: "#e5646e", docs: "#5aa9e6", style: "#c586e0",
    refactor: "#4ec9c0", perf: "#f0a35e", test: "#e8c864", build: "#b08968",
    ci: "#7f9cf5", chore: "#9aa5b1", revert: "#ef7a9a"
  })
  // custom keywords anywhere in a task, UPPERCASE only, optional trailing colon
  readonly property var wordColors: ({
    TODO: "#f0c05a", FIXME: "#ff6b6b", BUG: "#ff5d5d", HACK: "#ff9e64",
    NOTE: "#7dcfff", WIP: "#bb9af7", IDEA: "#9ece6a", URGENT: "#ff3b3b"
  })
  readonly property var commitRe: new RegExp("^(" + Object.keys(commitColors).join("|") + ")(\\([^)\\s]*\\))?(!)?:", "i")
  readonly property var wordRe: new RegExp("\\b(" + Object.keys(wordColors).join("|") + ")\\b:?")

  function escHtml(s: string): string {
    return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
  }
  function kwChip(s: string, fg: string): string {
    return "<span style=\"background-color:" + keywordBg + "; color:" + fg + "\">&nbsp;" + escHtml(s) + "&nbsp;</span>"
  }
  // returns rich text, use it with textFormat: Text.RichText
  function highlight(src: string): string {
    let out = ""
    let from = 0
    const c = commitRe.exec(src)
    if (c) {
      out += kwChip(c[0], commitColors[c[1].toLowerCase()])
      from = c[0].length
    }
    const re = new RegExp(wordRe.source, "g")
    re.lastIndex = from
    let m
    while ((m = re.exec(src)) !== null) {
      out += escHtml(src.slice(from, m.index)) + kwChip(m[0], wordColors[m[1]])
      from = m.index + m[0].length
    }
    return out + escHtml(src.slice(from))
  }

  // ---------- input line ----------
  readonly property color inputBg: "#B6B5B1"
  readonly property color inputBorder: "#B6B5B1"
  readonly property color inputText: "#031B2A"
  readonly property color inputHint: "#77756F"
  readonly property int inputH: 34
  readonly property int inputRadius: 0
  readonly property color caretColor: "#031B2A"              // block caret, same idea as the launcher
  readonly property real caretOpacity: 0.55

  // ---------- footer and empty state ----------
  readonly property color footerText: "#3b48a3"
  readonly property color footerError: "#D21F1F"
  readonly property color emptyText: "#3b48a3"

  // ---------- layout ----------
  readonly property int listW: 655
  readonly property int boardMaxW: 990
  readonly property int colW: 250                             // board column width
  readonly property real boardWidthRatio: 0.8                // share of the screen
  readonly property real boardHeightRatio: 0.7
  readonly property int gap: 8                                // between board columns
  readonly property int bodyH: 380                            // max height of list/board area
  readonly property int pad: 16
  readonly property int sectionGap: 14                        // header / body / input / footer
  readonly property int rowGap: 6
  readonly property int rowH: 34
  readonly property int headH: 34
  readonly property int rowRadius: 0
  readonly property int cardRadius: 0
  readonly property int rowInset: 12
  readonly property int indentStep: 18                        // per nesting level
  readonly property int cardPad: 10

  // ---------- GitHub (nerd font) ----------
  readonly property string repoGlyph: "\uea84"                // titles backed by a repo
  readonly property string issueGlyph: "\udb83\udec3"
  readonly property string issueClosedGlyph: "\udb80\udd34"
  readonly property string subIssueGlyph: "\udb81\ude0d"
  readonly property color issueChipBg: "#30363d"
  readonly property int cardIndent: 8                        // sub issues and nested tasks on the board

  // ---------- filter focus, marks, details ----------
  readonly property color filterFocusBg: "#011031"            // focused or hovered filter chip
  readonly property color filterFocusFg: "#ffffff"
  readonly property color pickedBg: "#ffffff"                // active chip, marked card
  readonly property color pickedFg: "#000000"
  readonly property color pickedFocusBg: "#c9d1ff"           // active and focused
  readonly property color detailFg: "#ffffff"
  readonly property string progressGlyph: "\uf4a0"
  readonly property string commentGlyph: "\uf41f"
  readonly property string milestoneGlyph: "\uf45d"
  readonly property string assigneeGlyph: "\uf415"

  function clip(s: string, max: int): string {
    return s.length <= max ? s : s.slice(0, Math.max(1, max - 1)) + "\u2026"
  }
}
