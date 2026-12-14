import std/[unittest, strutils]
import ../src/z3/context
import ../src/z3/sorts
import ../src/z3/terms
import ../src/z3/solver
import ../src/z3/model

suite "real to int, strings, SMT-LIB2 text and model constants":
  test "Given a Real d in (0, 1/2), when the floor of d + 1/2 is asked to be nonzero, then it is unsat":
    let ctx = newZ3Context()
    let d = ctx.mkConst("d", ctx.realSort)
    let half = ctx.mkRealLit("1/2")
    let s = ctx.newSolver()
    s.assert(d > ctx.mkRealLit("0"))
    s.assert(d < half)
    s.assert(mkNot(mkEq(mkToInt(d + half), ctx.mkIntLit(0))))
    check s.check() == csUnsat

  test "Given -1/2, when floored, then the Int is -1 (floor, not truncation)":
    let ctx = newZ3Context()
    let n = ctx.mkConst("n", ctx.intSort)
    let s = ctx.newSolver()
    s.assert(mkEq(n, mkToInt(ctx.mkRealLit("-1/2"))))
    check s.check() == csSat
    check s.getModel().evalInt(n) == -1

  test "Given three equal strings, when the count of distinct ones is asked to differ from 1, then it is unsat":
    let ctx = newZ3Context()
    let a = ctx.mkConst("a", ctx.stringSort)
    let b = ctx.mkConst("b", ctx.stringSort)
    let c = ctx.mkConst("c", ctx.stringSort)
    let one = ctx.mkIntLit(1)
    let zero = ctx.mkIntLit(0)
    let distinctCount = one + mkIte(mkNot(mkEq(b, a)), one, zero) +
      mkIte(mkAnd(mkNot(mkEq(c, a)), mkNot(mkEq(c, b))), one, zero)
    let s = ctx.newSolver()
    s.assert(mkEq(a, b))
    s.assert(mkEq(b, c))
    s.assert(mkNot(mkEq(distinctCount, one)))
    check s.check() == csUnsat

  test "Given a string literal with a NUL and an escape-looking text, when read back, then the bytes are kept and nothing is unescaped":
    let ctx = newZ3Context()
    let x = ctx.mkConst("x", ctx.stringSort)
    let s = ctx.newSolver()
    s.assert(mkEq(x, ctx.mkStringLit("ab\\u{41}")))
    check s.check() == csSat
    check s.getModel().evalString(x) == "ab\\u{5c}u{41}"  # Z3 prints its own escape for the backslash
    let y = ctx.mkConst("y", ctx.stringSort)
    let s2 = ctx.newSolver()
    s2.assert(mkEq(y, ctx.mkStringLit("a\0b")))
    check s2.check() == csSat
    check s2.getModel().evalString(y) == "a\\u{0}b"

  test "Given a solver, when written as SMT-LIB2 and read into another, then the second reaches the same verdict":
    let ctx = newZ3Context()
    let x = ctx.mkConst("x", ctx.realSort)
    let s = ctx.newSolver()
    s.assert(x > ctx.mkRealLit("2"))
    s.assert(x < ctx.mkRealLit("1"))
    let text = s.toSmtLib2("from the test")
    check text.startsWith("; from the test")
    check "(declare-fun x () Real)" in text
    check text.strip.endsWith("(check-sat)")
    let other = newZ3Context().newSolver()
    other.fromSmtLib2(text)
    check other.check() == csUnsat
    check s.check() == csUnsat

  test "Given an empty solver, when written as SMT-LIB2, then the formula is true and it reads back sat":
    let s = newZ3Context().newSolver()
    let text = s.toSmtLib2()
    let other = newZ3Context().newSolver()
    other.fromSmtLib2(text)
    check other.check() == csSat

  test "Given text that is not SMT-LIB2, when read, then it is a parser error":
    let s = newZ3Context().newSolver()
    var code = 0
    try:
      s.fromSmtLib2("(assert (> x")
    except Z3Error as e:
      code = e.code
    check code == 4

  test "Given a sat problem over Int, Real, Bool and String, when the model's constants are listed, then each is named in order with its value":
    let ctx = newZ3Context()
    let s = ctx.newSolver()
    let r = ctx.mkConst("r", ctx.realSort)
    let i = ctx.mkConst("i", ctx.intSort)
    let b = ctx.mkConst("b", ctx.boolSort)
    let t = ctx.mkConst("t", ctx.stringSort)
    s.assert(mkEq(r, ctx.mkRealLit("1/3")))
    s.assert(mkEq(i, ctx.mkIntLit(-2)))
    s.assert(mkEq(b, ctx.mkBool(false)))
    s.assert(mkEq(t, ctx.mkStringLit("hi")))
    check s.check() == csSat
    check s.getModel().constants() == @[("b", "false"), ("i", "-2"), ("r", "1/3"), ("t", "hi")]

  test "Given a Bool constant set true, when listed, then its value is true":
    let ctx = newZ3Context()
    let s = ctx.newSolver()
    let b = ctx.mkConst("b", ctx.boolSort)
    s.assert(b)
    check s.check() == csSat
    check s.getModel().constants() == @[("b", "true")]

  test "Given a non-string term, when evaluated as a string, then it is refused":
    let ctx = newZ3Context()
    let s = ctx.newSolver()
    let i = ctx.mkConst("i", ctx.intSort)
    s.assert(mkEq(i, ctx.mkIntLit(3)))
    check s.check() == csSat
    expect Z3Error:
      discard s.getModel().evalString(i)
