import std/unittest
import std/strutils
import ../src/z3/context

suite "Z3Context":
  test "Given no configuration, when a context is created, then it can be destroyed without crashing":
    block:
      let ctx = newZ3Context()
      discard ctx
    # `ctx` goes out of scope here; `=destroy` runs. Reaching this line
    # without a crash/segfault is the assertion.
    check true

  test "Given two independent contexts, when both are created, then they do not alias each other":
    let ctxA = newZ3Context()
    let ctxB = newZ3Context()
    check ctxA.raw != ctxB.raw

  test "Given a fresh context, when no Z3 call has failed, then checkError raises nothing":
    let ctx = newZ3Context()
    checkError(ctx)

suite "Z3 library version":
  test "Given the linked Z3 library, when its version is asked, then it is major.minor.build, the form `z3 --version` prints":
    let v = z3Version()
    let parts = v.split('.')
    check parts.len == 3
    for p in parts:
      check p.len > 0 and p.allCharsInSet(Digits)
