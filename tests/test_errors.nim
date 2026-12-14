import std/unittest
import ../src/z3/context
import ../src/z3/sorts
import ../src/z3/terms
import ../src/z3/solver
import ../src/z3/model

suite "Z3 error propagation":
  test "Given a syntactically invalid real literal, when built, then Z3Error is raised rather than returning a garbage term":
    let ctx = newZ3Context()
    expect(Z3Error):
      discard ctx.mkRealLit("not-a-number")

  test "Given two Int terms combined with a boolean connective (sort mismatch), when combined, then Z3Error is raised":
    let ctx = newZ3Context()
    let a = ctx.mkIntLit(1)
    let b = ctx.mkIntLit(2)
    expect(Z3Error):
      discard mkAnd(a, b)

  test "Given Int terms passed to the other boolean connectives (sort mismatch), when combined, then Z3Error is raised":
    # mkAnd already covers the family (they share Z3's Bool-sort check), but
    # each wraps a different Z3 C function, so each needs its own call to
    # actually exercise it (checked empirically: Z3 5.1.0 raises
    # Z3_EXCEPTION for all four, unlike the arithmetic/comparison family —
    # see terms.nim's module doc).
    let ctx = newZ3Context()
    let a = ctx.mkIntLit(1)
    let b = ctx.mkIntLit(2)
    let flag = ctx.mkConst("flag", ctx.boolSort)
    expect(Z3Error):
      discard mkOr(a, b)
    expect(Z3Error):
      discard mkNot(a)
    expect(Z3Error):
      discard mkImplies(a, b)
    expect(Z3Error):
      discard mkIte(a, flag, flag) # condition must be Bool

  test "Given a non-Bool term, when asserted, then Z3Error is raised":
    let ctx = newZ3Context()
    let s = ctx.newSolver()
    expect(Z3Error):
      s.assert(ctx.mkIntLit(5))

  test "Given a non-Bool term, when asserted with a track label, then Z3Error is raised":
    let ctx = newZ3Context()
    let s = ctx.newSolver()
    expect(Z3Error):
      s.assertAndTrack(ctx.mkIntLit(5), "bad")

  test "Given a solver that has not been checked sat, when getModel is called, then Z3Error is raised rather than an unusable model":
    let ctx = newZ3Context()
    let x = ctx.mkConst("x", ctx.intSort)
    let s = ctx.newSolver()
    s.assert(x > ctx.mkIntLit(10))
    s.assert(x < ctx.mkIntLit(0))
    check s.check() == csUnsat
    expect(Z3Error):
      discard s.getModel()

  test "Given an error already happened on a context, when a later valid call runs, then it succeeds (the error code does not stick)":
    let ctx = newZ3Context()
    expect(Z3Error):
      discard ctx.mkRealLit("not-a-number")
    let ok = ctx.mkIntLit(5)
    checkError(ctx) # must not raise
    discard ok
