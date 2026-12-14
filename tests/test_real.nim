import std/unittest
import ../src/z3/context
import ../src/z3/sorts
import ../src/z3/terms
import ../src/z3/solver
import ../src/z3/model

suite "real arithmetic":
  test "Given x == 1 / 3 for a Real x, when solved, then the model holds the exact rational 1/3":
    let ctx = newZ3Context()
    let x = ctx.mkConst("x", ctx.realSort)
    let s = ctx.newSolver()
    s.assert(mkEq(x, ctx.mkRealLit("1") / ctx.mkRealLit("3")))
    check s.check() == csSat
    check s.getModel().evalReal(x) == "1/3"

  test "Given x * x == 2 and x > 0, when solved, then Z3 finds a model (nonlinear, irrational root)":
    let ctx = newZ3Context()
    let x = ctx.mkConst("x", ctx.realSort)
    let s = ctx.newSolver()
    s.assert(mkEq(x * x, ctx.mkRealLit("2")))
    s.assert(x > ctx.mkRealLit("0"))
    check s.check() == csSat

  test "Given x * x == 2 over the Int sort, when solved, then it is unsat (the Real answer above is not an Int)":
    let ctx = newZ3Context()
    let x = ctx.mkConst("x", ctx.intSort)
    let s = ctx.newSolver()
    s.assert(mkEq(x * x, ctx.mkIntLit(2)))
    check s.check() == csUnsat

  test "Given y > 0 and x == 6 / y, when asked for x * y != 6, then it is unsat (nonlinear identity, proved by refutation)":
    let ctx = newZ3Context()
    let x = ctx.mkConst("x", ctx.realSort)
    let y = ctx.mkConst("y", ctx.realSort)
    let s = ctx.newSolver()
    s.assert(y > ctx.mkRealLit("0"))
    s.assert(mkEq(x, ctx.mkRealLit("6") / y))
    s.assert(mkNot(mkEq(x * y, ctx.mkRealLit("6"))))
    check s.check() == csUnsat

  test "Given a Real division by zero, when both x / 0 == 1 and x / 0 == 2 are asked, then each is satisfiable alone (Z3 leaves it unconstrained)":
    let ctx = newZ3Context()
    let x = ctx.mkConst("x", ctx.realSort)
    let zero = ctx.mkRealLit("0")
    for want in ["1", "2"]:
      let s = ctx.newSolver()
      s.assert(mkEq(x / zero, ctx.mkRealLit(want)))
      check s.check() == csSat

  test "Given an Int n == 7, when converted with mkToReal and divided by 2, then the result is 7/2 (not the Int quotient 3)":
    let ctx = newZ3Context()
    let n = ctx.mkConst("n", ctx.intSort)
    let q = ctx.mkConst("q", ctx.realSort)
    let s = ctx.newSolver()
    s.assert(mkEq(n, ctx.mkIntLit(7)))
    s.assert(mkEq(q, mkToReal(n) / ctx.mkRealLit("2")))
    check s.check() == csSat
    check s.getModel().evalReal(q) == "7/2"
