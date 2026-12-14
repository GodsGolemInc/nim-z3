import std/unittest
import ../src/z3/context
import ../src/z3/sorts
import ../src/z3/terms
import ../src/z3/solver
import ../src/z3/model

suite "model value extraction":
  test "Given x == 7, when sat and a model is read, then evalInt returns 7":
    let ctx = newZ3Context()
    let x = ctx.mkConst("x", ctx.intSort)
    let s = ctx.newSolver()
    s.assert(mkEq(x, ctx.mkIntLit(7)))
    check s.check() == csSat
    let m = s.getModel()
    check m.evalInt(x) == 7

  test "Given b == true, when sat and a model is read, then evalBool returns true":
    let ctx = newZ3Context()
    let b = ctx.mkConst("b", ctx.boolSort)
    let s = ctx.newSolver()
    s.assert(b)
    check s.check() == csSat
    let m = s.getModel()
    check m.evalBool(b) == true

  test "Given b == false, when sat and a model is read, then evalBool returns false":
    let ctx = newZ3Context()
    let b = ctx.mkConst("b", ctx.boolSort)
    let s = ctx.newSolver()
    s.assert(mkNot(b))
    check s.check() == csSat
    let m = s.getModel()
    check m.evalBool(b) == false

  test "Given r == 1/3, when sat and a model is read, then evalReal returns \"1/3\"":
    let ctx = newZ3Context()
    let r = ctx.mkConst("r", ctx.realSort)
    let s = ctx.newSolver()
    s.assert(mkEq(r, ctx.mkRealLit("1/3")))
    check s.check() == csSat
    let m = s.getModel()
    check m.evalReal(r) == "1/3"

  test "Given a constant the model leaves unconstrained, when read, then a value is still returned (model completion)":
    let ctx = newZ3Context()
    let x = ctx.mkConst("x", ctx.intSort) # No assertion mentions x at all.
    let s = ctx.newSolver()
    s.assert(ctx.mkBool(true)) # Keep the solver non-trivial without touching x.
    check s.check() == csSat
    let m = s.getModel()
    discard m.evalInt(x) # Must not raise Z3Error for lack of a value.
