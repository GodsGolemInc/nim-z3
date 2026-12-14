import std/unittest
import ../src/z3/context
import ../src/z3/sorts
import ../src/z3/terms
import ../src/z3/solver

suite "sat / unsat":
  test "Given 0 < x < 10, when checked, then the solver reports sat":
    let ctx = newZ3Context()
    let x = ctx.mkConst("x", ctx.intSort)
    let s = ctx.newSolver()
    s.assert(x > ctx.mkIntLit(0))
    s.assert(x < ctx.mkIntLit(10))
    check s.check() == csSat

  test "Given x < 0 and x > 10, when checked, then the solver reports unsat":
    let ctx = newZ3Context()
    let x = ctx.mkConst("x", ctx.intSort)
    let s = ctx.newSolver()
    s.assert(x < ctx.mkIntLit(0))
    s.assert(x > ctx.mkIntLit(10))
    check s.check() == csUnsat

  test "Given a bare true literal, when checked, then the solver reports sat":
    let ctx = newZ3Context()
    let s = ctx.newSolver()
    s.assert(ctx.mkBool(true))
    check s.check() == csSat

  test "Given a bare false literal, when checked, then the solver reports unsat":
    let ctx = newZ3Context()
    let s = ctx.newSolver()
    s.assert(ctx.mkBool(false))
    check s.check() == csUnsat
