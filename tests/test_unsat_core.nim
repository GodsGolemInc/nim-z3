import std/unittest
import ../src/z3/context
import ../src/z3/sorts
import ../src/z3/terms
import ../src/z3/solver

suite "unsat core":
  test "Given two conflicting tracked assertions and one unrelated one, when unsat, then the core names exactly the conflicting pair":
    let ctx = newZ3Context()
    let x = ctx.mkConst("x", ctx.intSort)
    let s = ctx.newSolver()
    s.assertAndTrack(x > ctx.mkIntLit(10), "x-gt-10")
    s.assertAndTrack(x < ctx.mkIntLit(0), "x-lt-0")
    s.assertAndTrack(x < ctx.mkIntLit(20), "x-lt-20")

    check s.check() == csUnsat
    let core = s.unsatCore()
    check core.len == 2
    check "x-gt-10" in core
    check "x-lt-0" in core
    check "x-lt-20" notin core

  test "Given three satisfiable tracked assertions, when checked, then the core is empty":
    let ctx = newZ3Context()
    let x = ctx.mkConst("x", ctx.intSort)
    let s = ctx.newSolver()
    s.assertAndTrack(x > ctx.mkIntLit(0), "a")
    s.assertAndTrack(x < ctx.mkIntLit(10), "b")

    check s.check() == csSat
    check s.unsatCore().len == 0

  test "Given labels that Z3 would quote when printing (spaces, a colon, a hash), when unsat, then the core returns each label exactly as passed":
    let ctx = newZ3Context()
    let x = ctx.mkConst("x", ctx.intSort)
    let s = ctx.newSolver()
    s.assertAndTrack(x > ctx.mkIntLit(10), "pre: cells 0 and 1 are separate")
    s.assertAndTrack(x < ctx.mkIntLit(0), "rule #2 (x < 0)")

    check s.check() == csUnsat
    let core = s.unsatCore()
    check core.len == 2
    check "pre: cells 0 and 1 are separate" in core
    check "rule #2 (x < 0)" in core
