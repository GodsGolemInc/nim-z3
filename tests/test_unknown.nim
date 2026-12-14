import std/unittest
import ../src/z3/context
import ../src/z3/sorts
import ../src/z3/terms
import ../src/z3/solver

suite "unknown":
  test "Given a resource limit of 1, when checking even a trivial goal, then the result is csUnknown with a non-empty reason":
    let ctx = newZ3Context()
    let x = ctx.mkConst("x", ctx.intSort)
    let s = ctx.newSolver()
    s.setResourceLimit(1)
    s.assert(x > ctx.mkIntLit(0))

    check s.check() == csUnknown
    check s.reasonUnknown().len > 0
