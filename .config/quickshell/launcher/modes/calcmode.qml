import Quickshell
import "calc.js" as Calc

Mode {
  pattern: /^=/
  label: "calc"
  results: active ? build() : []

  function build(): var {
    if (term === "") return []
    try {
      const v = Calc.evalExpr(term)
      if (!Number.isFinite(v)) return []
      const s = String(parseFloat(v.toPrecision(12)))
      return [{ label: s, sub: "enter copies", value: s }]
    } catch (e) {
      return []
    }
  }

  onSelected: item => {
    Quickshell.execDetached(["wl-copy", item.value])
    done()
  }
}
