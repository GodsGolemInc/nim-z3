## Z3 terms: constants, literals, and the linear arithmetic / comparison /
## boolean connectives this package supports, plus reading an array.
##
## `Term` carries no sort information at the Nim type level — a `Term` built
## from a Bool constant and one built from an Int constant are the same Nim
## type. `checkError` after every operator here is what catches a caller's
## sort mistake, turning it into `Z3Error` instead of an unusable `Term`.
##
## Not every mismatch is caught the same way, though — checked against Z3
## 5.1.0's C API directly (not assumed): `Z3_mk_and`/`Z3_mk_or`/`Z3_mk_not`/
## `Z3_mk_implies` do reject non-Bool arguments (`Z3_EXCEPTION`), but
## `Z3_mk_lt`/`Z3_mk_eq` accepted a Bool and an Int argument together with no
## error at all, and every one of `+`/`-`/`*`/`div`/`<`/`<=`/`>`/`>=`/`mkEq`
## accepted an Int and a Real together with no error either (Z3 appears to
## coerce freely between them there). So `checkError` on those nine is
## honest about what it catches upstream telling it about — it does not,
## by itself, make every possible sort mistake a `Z3Error`, and this
## package's own mutation testing has no way to exercise
## those nine `checkError` calls without Z3 raising something on the
## sorts this package exposes (Bool/Int/Real) — documented here rather than
## deleted, since a later Z3 version tightening this is exactly the case
## `checkError` exists for. `tests/test_errors.nim` exercises the four
## boolean connectives, which are known to fail.

import ./context
import ./ffi
import ./sorts

type
  Term* = object
    ctx: Z3Context
    handle: Z3Ast

proc raw*(t: Term): Z3Ast {.raises: [].} =
  t.handle

proc context*(t: Term): Z3Context {.raises: [].} =
  t.ctx

proc mkConst*(ctx: Z3Context, name: string, sort: Sort): Term {.raises: [].} =
  ## A free constant of the given sort, named `name`. Z3 allows any name and
  ## hash-conses equal (name, sort) pairs to the same AST, so this cannot
  ## fail.
  let sym = z3MkStringSymbol(ctx.raw, name.cstring)
  Term(ctx: ctx, handle: z3MkConst(ctx.raw, sym, sort.raw))

proc mkIntLit*(ctx: Z3Context, value: int): Term {.raises: [].} =
  ## An integer literal. `$value` is always a syntactically valid Z3
  ## numeral, so this cannot fail.
  Term(ctx: ctx, handle: z3MkNumeral(ctx.raw, cstring($value), intSort(ctx).raw))

proc mkRealLit*(ctx: Z3Context, rational: string): Term {.raises: [Z3Error].} =
  ## A real literal from a numerator/denominator string such as `"1/3"`
  ## (a plain integer or decimal string is accepted too). Z3 parses
  ## `rational`; a malformed string is not validated here — it surfaces as
  ## `Z3Error` from Z3's own parser.
  let ast = z3MkNumeral(ctx.raw, rational.cstring, realSort(ctx).raw)
  checkError(ctx)
  Term(ctx: ctx, handle: ast)

proc mkStringLit*(ctx: Z3Context, value: string): Term {.raises: [Z3Error].} =
  ## A string literal holding exactly the bytes of `value`, read as
  ## characters 0..255 (`Z3_mk_lstring`: no escape is interpreted, so
  ## `"\\u{41}"` stays six characters and a NUL byte is kept). A `value`
  ## longer than `high(cuint)` bytes is refused rather than truncated.
  if value.len.uint64 > high(cuint).uint64:
    raise (ref Z3Error)(code: -1, msg: "string literal of " & $value.len & " bytes is longer than Z3 accepts")
  let ast = z3MkLString(ctx.raw, cuint(value.len), value.cstring)
  checkError(ctx)
  Term(ctx: ctx, handle: ast)

proc mkBool*(ctx: Z3Context, value: bool): Term {.raises: [].} =
  Term(ctx: ctx, handle: (if value: z3MkTrue(ctx.raw) else: z3MkFalse(ctx.raw)))

# ── Linear arithmetic ─────────────────────────────────────────────────

proc `+`*(a, b: Term): Term {.raises: [Z3Error].} =
  var args = [a.handle, b.handle]
  let ast = z3MkAdd(a.ctx.raw, 2, addr args[0])
  checkError(a.ctx)
  Term(ctx: a.ctx, handle: ast)

proc `-`*(a, b: Term): Term {.raises: [Z3Error].} =
  var args = [a.handle, b.handle]
  let ast = z3MkSub(a.ctx.raw, 2, addr args[0])
  checkError(a.ctx)
  Term(ctx: a.ctx, handle: ast)

proc `*`*(a, b: Term): Term {.raises: [Z3Error].} =
  var args = [a.handle, b.handle]
  let ast = z3MkMul(a.ctx.raw, 2, addr args[0])
  checkError(a.ctx)
  Term(ctx: a.ctx, handle: ast)

proc `div`*(a, b: Term): Term {.raises: [Z3Error].} =
  ## Integer division per the SMT-LIB2 Ints theory Z3 implements: for a
  ## positive divisor, this floors (rounds toward negative infinity), which
  ## coincides with Nim's own `div` (truncation) whenever both operands are
  ## non-negative — the only case this package's callers rely on (money
  ## amounts). Negative operands are not verified to agree with Nim's
  ## `div` and should not be assumed to.
  let ast = z3MkDiv(a.ctx.raw, a.handle, b.handle)
  checkError(a.ctx)
  Term(ctx: a.ctx, handle: ast)

# ── Real arithmetic ───────────────────────────────────────────────────

proc `/`*(a, b: Term): Term {.raises: [Z3Error].} =
  ## Real division (the same `Z3_mk_div` that `div` uses; on Real operands
  ## Z3 reads it as exact division, not as a flooring one). A zero divisor
  ## is not an error and not a value: Z3 leaves `x / 0` unconstrained (SMT-LIB2),
  ## so a property that holds must hold for every value `x / 0` could take.
  ## Two Real operands whose product is not linear (`x * y`, `x / y`) are
  ## decided by Z3's nonlinear solver, which is complete for real arithmetic
  ## but can be slow.
  let ast = z3MkDiv(a.ctx.raw, a.handle, b.handle)
  checkError(a.ctx)
  Term(ctx: a.ctx, handle: ast)

proc mkToReal*(t: Term): Term {.raises: [Z3Error].} =
  ## The Real with the value of the Int term `t`. Z3 also coerces silently
  ## between Int and Real in the operators above; this states it.
  let ast = z3MkInt2Real(t.ctx.raw, t.handle)
  checkError(t.ctx)
  Term(ctx: t.ctx, handle: ast)

proc mkToInt*(t: Term): Term {.raises: [Z3Error].} =
  ## The Int floor of the Real term `t` (`to_int` of SMT-LIB2): the largest
  ## integer not greater than `t`, so `-1/2` maps to `-1`, not `0`. Like the
  ## arithmetic operators, Z3 5.3.3 accepts a non-Real `t` here without an
  ## error (checked: a Bool argument), so `checkError` does not catch that.
  let ast = z3MkReal2Int(t.ctx.raw, t.handle)
  checkError(t.ctx)
  Term(ctx: t.ctx, handle: ast)

# ── Comparison ────────────────────────────────────────────────────────

proc `<`*(a, b: Term): Term {.raises: [Z3Error].} =
  let ast = z3MkLt(a.ctx.raw, a.handle, b.handle)
  checkError(a.ctx)
  Term(ctx: a.ctx, handle: ast)

proc `<=`*(a, b: Term): Term {.raises: [Z3Error].} =
  let ast = z3MkLe(a.ctx.raw, a.handle, b.handle)
  checkError(a.ctx)
  Term(ctx: a.ctx, handle: ast)

proc `>`*(a, b: Term): Term {.raises: [Z3Error].} =
  let ast = z3MkGt(a.ctx.raw, a.handle, b.handle)
  checkError(a.ctx)
  Term(ctx: a.ctx, handle: ast)

proc `>=`*(a, b: Term): Term {.raises: [Z3Error].} =
  let ast = z3MkGe(a.ctx.raw, a.handle, b.handle)
  checkError(a.ctx)
  Term(ctx: a.ctx, handle: ast)

proc mkEq*(a, b: Term): Term {.raises: [Z3Error].} =
  let ast = z3MkEq(a.ctx.raw, a.handle, b.handle)
  checkError(a.ctx)
  Term(ctx: a.ctx, handle: ast)

# ── Boolean connectives ───────────────────────────────────────────────

proc mkAnd*(a, b: Term): Term {.raises: [Z3Error].} =
  var args = [a.handle, b.handle]
  let ast = z3MkAnd(a.ctx.raw, 2, addr args[0])
  checkError(a.ctx)
  Term(ctx: a.ctx, handle: ast)

proc mkOr*(a, b: Term): Term {.raises: [Z3Error].} =
  var args = [a.handle, b.handle]
  let ast = z3MkOr(a.ctx.raw, 2, addr args[0])
  checkError(a.ctx)
  Term(ctx: a.ctx, handle: ast)

proc mkNot*(a: Term): Term {.raises: [Z3Error].} =
  let ast = z3MkNot(a.ctx.raw, a.handle)
  checkError(a.ctx)
  Term(ctx: a.ctx, handle: ast)

proc mkImplies*(a, b: Term): Term {.raises: [Z3Error].} =
  let ast = z3MkImplies(a.ctx.raw, a.handle, b.handle)
  checkError(a.ctx)
  Term(ctx: a.ctx, handle: ast)

proc mkIte*(cond, thenTerm, elseTerm: Term): Term {.raises: [Z3Error].} =
  let ast = z3MkIte(cond.ctx.raw, cond.handle, thenTerm.handle, elseTerm.handle)
  checkError(cond.ctx)
  Term(ctx: cond.ctx, handle: ast)

# ── Arrays ────────────────────────────────────────────────────────────

proc mkSelect*(arr, index: Term): Term {.raises: [Z3Error].} =
  ## The value `arr` maps `index` to. Writing (`Z3_mk_store`) is not wrapped:
  ## no caller writes yet.
  let ast = z3MkSelect(arr.ctx.raw, arr.handle, index.handle)
  checkError(arr.ctx)
  Term(ctx: arr.ctx, handle: ast)
