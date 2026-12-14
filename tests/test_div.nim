import std/unittest
import ../src/z3/context
import ../src/z3/sorts
import ../src/z3/terms
import ../src/z3/solver
import ../src/z3/model

suite "integer division":
  test "Given x == 7 div 2, when solved, then the model agrees with Nim's own truncating div for non-negative operands":
    let ctx = newZ3Context()
    let x = ctx.mkConst("x", ctx.intSort)
    let s = ctx.newSolver()
    s.assert(mkEq(x, ctx.mkIntLit(7) div ctx.mkIntLit(2)))
    check s.check() == csSat
    let m = s.getModel()
    check m.evalInt(x) == 7 div 2

  test "Given 7 div 2, when solved, then the result truncates toward zero rather than rounding to the nearest integer":
    let ctx = newZ3Context()
    let x = ctx.mkConst("x", ctx.intSort)
    let s = ctx.newSolver()
    s.assert(mkEq(x, ctx.mkIntLit(7) div ctx.mkIntLit(2)))
    check s.check() == csSat
    let m = s.getModel()
    check m.evalInt(x) == 3 # not 4 — division truncates, it does not round
