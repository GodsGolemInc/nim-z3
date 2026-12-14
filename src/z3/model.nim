## Z3 model: reading concrete Int/Bool/Real values out of a satisfying
## assignment.

import std/[algorithm, strutils]
import ./context
import ./ffi
import ./terms
import ./solver

type
  ModelObj = object
    ctx: Z3Context
    handle: Z3ModelPtr

  Model* = ref ModelObj
    ## `Z3_model` is independently reference-counted, same as `Z3_solver`
    ## (see `solver.nim`). `Z3_solver_get_model` returns one with refcount
    ## 0 — `getModel` `inc_ref`s it immediately so it outlives the call.

proc `=destroy`(o: var ModelObj) =
  if o.ctx != nil and not o.handle.isNil:
    z3ModelDecRef(o.ctx.raw, o.handle)
  # A user-defined `=destroy` replaces the generated one, so the `ctx`
  # field is not released unless done here; after the `dec_ref`, which
  # still needs the context.
  `=destroy`(o.ctx)

proc getModel*(s: Solver): Model {.raises: [Z3Error].} =
  ## The model witnessing the last `check()`. Meaningful only after a check
  ## that returned `csSat`.
  let ctx = s.context
  let h = z3SolverGetModel(ctx.raw, s.raw)
  checkError(ctx)
  z3ModelIncRef(ctx.raw, h)
  Model(ctx: ctx, handle: h)

proc evalRaw(m: Model, t: Term): Z3Ast {.raises: [Z3Error].} =
  ## `modelCompletion = true`: constants the model leaves unconstrained get
  ## an arbitrary value of their sort rather than failing — the honest
  ## reading for "evaluate this term against the witness", since an
  ## unconstrained constant genuinely has *some* value in that witness.
  var v: Z3Ast
  let ok = z3ModelEval(m.ctx.raw, m.handle, t.raw, true, addr v)
  checkError(m.ctx)
  if not ok:
    raise (ref Z3Error)(code: -1, msg: "Z3_model_eval could not evaluate the term against this model")
  v

proc evalInt*(m: Model, t: Term): int {.raises: [Z3Error, ValueError].} =
  let v = m.evalRaw(t)
  let s = $z3GetNumeralString(m.ctx.raw, v)
  checkError(m.ctx)
  parseInt(s)

proc evalReal*(m: Model, t: Term): string {.raises: [Z3Error].} =
  ## The exact rational value, as Z3 prints it (`"p/q"`, or a bare integer
  ## when the denominator is 1) — never rounded to a float, so a value like
  ## `1/3` is not lost to imprecision.
  let v = m.evalRaw(t)
  let s = $z3GetNumeralString(m.ctx.raw, v)
  checkError(m.ctx)
  s

proc renderValue(m: Model, v: Z3Ast): string {.raises: [Z3Error].} =
  ## A model value as text: an exact numeral as `evalReal` prints it, a
  ## string literal as its characters (Z3 escapes those outside printable
  ## ASCII as `\\u{..}`), anything else (a Bool prints as `true` or
  ## `false`) as Z3 prints the term.
  if z3IsNumeralAst(m.ctx.raw, v):
    result = $z3GetNumeralString(m.ctx.raw, v)
  elif z3IsString(m.ctx.raw, v):
    result = $z3GetString(m.ctx.raw, v)
  else:
    result = $z3AstToString(m.ctx.raw, v)
  checkError(m.ctx)

proc evalString*(m: Model, t: Term): string {.raises: [Z3Error].} =
  ## The value of a String term in the witness, with Z3's escapes for
  ## characters outside printable ASCII.
  let v = m.evalRaw(t)
  if not z3IsString(m.ctx.raw, v):
    raise (ref Z3Error)(code: -1, msg: "model value is not a string literal")
  result = $z3GetString(m.ctx.raw, v)
  checkError(m.ctx)

proc constants*(m: Model): seq[(string, string)] {.raises: [Z3Error].} =
  ## Every constant the model assigns, as (name, value) in ascending name
  ## order, with values rendered as `renderValue` does. A constant the model
  ## leaves out (its value does not matter) is not listed.
  let n = int(z3ModelGetNumConsts(m.ctx.raw, m.handle))
  checkError(m.ctx)
  for i in 0 ..< n:
    let decl = z3ModelGetConstDecl(m.ctx.raw, m.handle, cuint(i))
    checkError(m.ctx)
    let v = z3ModelGetConstInterp(m.ctx.raw, m.handle, decl)
    checkError(m.ctx)
    if v.isNil: continue
    result.add(($z3GetSymbolString(m.ctx.raw, z3GetDeclName(m.ctx.raw, decl)), m.renderValue(v)))
  result.sort(proc(a, b: (string, string)): int = cmp(a[0], b[0]))

proc evalBool*(m: Model, t: Term): bool {.raises: [Z3Error].} =
  let v = m.evalRaw(t)
  let lb = z3GetBoolValue(m.ctx.raw, v)
  checkError(m.ctx)
  if lb == Z3LBool(1): true
  elif lb == Z3LBool(-1): false
  else:
    raise (ref Z3Error)(code: -1, msg: "model value is not a definite boolean (Z3_L_UNDEF)")
