import std/unittest
import ../src/z3/context
import ../src/z3/sorts
import ../src/z3/terms
import ../src/z3/solver

suite "Z3 arrays (read only)":
  test "Given an Int-to-Int array, when the same index is read twice, then the two reads cannot differ":
    let ctx = newZ3Context()
    let a = ctx.mkConst("a", ctx.arraySort(ctx.intSort, ctx.intSort))
    let i = ctx.mkConst("i", ctx.intSort)
    let j = ctx.mkConst("j", ctx.intSort)
    let s = ctx.newSolver()
    s.assert(mkEq(i, j))
    s.assert(mkNot(mkEq(mkSelect(a, i), mkSelect(a, j))))
    check s.check() == csUnsat

  test "Given an Int-to-Int array, when two different indices are read, then the reads may differ":
    let ctx = newZ3Context()
    let a = ctx.mkConst("a", ctx.arraySort(ctx.intSort, ctx.intSort))
    let s = ctx.newSolver()
    s.assert(mkNot(mkEq(mkSelect(a, ctx.mkIntLit(0)), mkSelect(a, ctx.mkIntLit(1)))))
    check s.check() == csSat

  test "Given a term that is not an array, when it is read with an index, then Z3Error is raised":
    let ctx = newZ3Context()
    expect(Z3Error):
      discard mkSelect(ctx.mkIntLit(3), ctx.mkIntLit(0))
