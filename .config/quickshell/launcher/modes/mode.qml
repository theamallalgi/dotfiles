import Quickshell

// base type for every launcher mode
Scope {
  id: mode

  property var pattern: null       // regex that claims the input; null means fallback mode
  property string label: ""        // shown on the right of the input bar
  property string query: ""        // full input text, set by the launcher
  property bool active: false      // true only while this mode is in use
  property bool canBack: false     // true when Esc should step back instead of closing
  property var results: []         // items: { label, sub, ...whatever selected needs }

  // input text with the prefix removed
  readonly property string term: pattern ? query.replace(pattern, "").trim() : query

  signal selected(var item, bool force)   // Enter on a result
  signal stepBack()                       // Esc or Backspace while canBack
  signal reset()                          // launcher just opened
  signal fill(string text)                // put text into the input
  signal done()                           // close the launcher

  function claims(q: string): bool { return pattern !== null && pattern.test(q) }
}
