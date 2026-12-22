.pragma library

// recursive descent parser: no eval, so nothing typed can run as code
function evalExpr(src) {
  const s = src.replace(/\s+/g, "").toLowerCase()
  let i = 0
  const fns = {
    sqrt: Math.sqrt, sin: Math.sin, cos: Math.cos, tan: Math.tan,
    ln: Math.log, log: Math.log10, abs: Math.abs,
    floor: Math.floor, ceil: Math.ceil, round: Math.round
  }
  const consts = { pi: Math.PI, e: Math.E }

  function expr() {
    let v = mul()
    while (s[i] === "+" || s[i] === "-") {
      const op = s[i++]
      const r = mul()
      v = op === "+" ? v + r : v - r
    }
    return v
  }
  function mul() {
    let v = pow()
    while (s[i] === "*" || s[i] === "/" || s[i] === "%") {
      const op = s[i++]
      const r = pow()
      v = op === "*" ? v * r : op === "/" ? v / r : v % r
    }
    return v
  }
  function pow() {
    const b = unary()
    if (s[i] === "^") { i++; return Math.pow(b, pow()) }
    return b
  }
  function unary() {
    if (s[i] === "-") { i++; return -unary() }
    if (s[i] === "+") { i++; return unary() }
    return atom()
  }
  function atom() {
    if (s[i] === "(") {
      i++
      const v = expr()
      if (s[i] !== ")") throw new Error("paren")
      i++
      return v
    }
    const num = /^(\d+\.?\d*|\.\d+)(e[+-]?\d+)?/.exec(s.slice(i))
    if (num) { i += num[0].length; return parseFloat(num[0]) }
    const id = /^[a-z]+/.exec(s.slice(i))
    if (!id) throw new Error("token")
    i += id[0].length
    if (id[0] in consts) return consts[id[0]]
    if (id[0] in fns && s[i] === "(") {
      i++
      const v = expr()
      if (s[i] !== ")") throw new Error("paren")
      i++
      return fns[id[0]](v)
    }
    throw new Error("name")
  }

  const v = expr()
  if (i !== s.length) throw new Error("trailing")
  return v
}
