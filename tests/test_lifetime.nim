import std/unittest
import std/posix
import ../src/z3/context
import ../src/z3/sorts
import ../src/z3/terms
import ../src/z3/solver
import ../src/z3/model

proc peakRssBytes(): int =
  ## The process's peak resident set size so far. `ru_maxrss` is bytes on
  ## macOS and kilobytes on Linux.
  var usage: Rusage
  doAssert getrusage(RUSAGE_SELF, addr usage) == 0, "getrusage failed"
  when defined(macosx):
    int(usage.ru_maxrss)
  else:
    int(usage.ru_maxrss) * 1024

proc solveOnce() =
  ## One full round trip in a context of its own: solver, check, model, eval.
  let ctx = newZ3Context()
  let x = ctx.mkConst("x", ctx.realSort)
  let s = ctx.newSolver()
  s.assert(mkEq(x, ctx.mkRealLit("1/3")))
  doAssert s.check() == csSat
  doAssert s.getModel().evalReal(x) == "1/3"

suite "lifetime of a context":
  test "Given a context used by a solver and a model, when all three go out of scope, repeated 200 times, then the peak memory stays bounded (the context is released)":
    # Before the solver and model released their reference to the context,
    # every round trip kept its context (about 10 MB of Z3 memory) alive
    # until the process exited: 200 round trips needed about 2 GB.
    for _ in 0 ..< 5: solveOnce()
    let before = peakRssBytes()
    for _ in 0 ..< 200: solveOnce()
    let grown = peakRssBytes() - before
    check grown < 256 * 1024 * 1024
