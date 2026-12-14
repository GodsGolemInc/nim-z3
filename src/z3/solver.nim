## Z3 solver: assertions, tracked assertions (for unsat cores), and check.

import ./context
import ./ffi
import ./terms

type
  CheckResult* = enum
    csSat
    csUnsat
    csUnknown

  SolverObj = object
    ctx: Z3Context
    handle: Z3SolverPtr

  Solver* = ref SolverObj
    ## `Z3_solver` is independently reference-counted even under
    ## `Z3_mk_context` (see `ffi.nim`), so this wrapper owns exactly one
    ## `inc_ref`/`dec_ref` pair.

proc `=destroy`(o: var SolverObj) =
  if o.ctx != nil and not o.handle.isNil:
    z3SolverDecRef(o.ctx.raw, o.handle)
  # A user-defined `=destroy` replaces the generated one, so the `ctx`
  # field is not released unless done here; after the `dec_ref`, which
  # still needs the context.
  `=destroy`(o.ctx)

proc newSolver*(ctx: Z3Context): Solver {.raises: [].} =
  let h = z3MkSolver(ctx.raw)
  z3SolverIncRef(ctx.raw, h)
  Solver(ctx: ctx, handle: h)

proc raw*(s: Solver): Z3SolverPtr {.raises: [].} =
  s.handle

proc context*(s: Solver): Z3Context {.raises: [].} =
  s.ctx

proc `assert`*(s: Solver, t: Term) {.raises: [Z3Error].} =
  z3SolverAssert(s.ctx.raw, s.handle, t.raw)
  checkError(s.ctx)

proc assertAndTrack*(s: Solver, t: Term, label: string) {.raises: [Z3Error].} =
  ## Asserts `t`, tagged with a fresh Bool constant named `label`. If the
  ## solver becomes unsat, `unsatCore()` reports which labels were needed —
  ## `label` is how a caller maps a core entry back to the rule it came from.
  let labelConst = z3MkConst(s.ctx.raw,
                              z3MkStringSymbol(s.ctx.raw, label.cstring),
                              z3MkBoolSort(s.ctx.raw))
  z3SolverAssertAndTrack(s.ctx.raw, s.handle, t.raw, labelConst)
  checkError(s.ctx)

proc check*(s: Solver): CheckResult {.raises: [Z3Error].} =
  let r = z3SolverCheck(s.ctx.raw, s.handle)
  checkError(s.ctx)
  if r == Z3LBool(1): csSat
  elif r == Z3LBool(-1): csUnsat
  else: csUnknown

proc unsatCore*(s: Solver): seq[string] {.raises: [Z3Error].} =
  ## The labels passed to `assertAndTrack` for the assertions that made the
  ## last `check()` unsat. Empty if the last check was not unsat, or if no
  ## assertion was tracked.
  let vec = z3SolverGetUnsatCore(s.ctx.raw, s.handle)
  checkError(s.ctx)
  z3AstVectorIncRef(s.ctx.raw, vec)
  let n = int(z3AstVectorSize(s.ctx.raw, vec))
  result = newSeq[string](n)
  for i in 0 ..< n:
    let a = z3AstVectorGet(s.ctx.raw, vec, cuint(i))
    # The label is the constant's symbol. Printing the constant instead
    # (`Z3_ast_to_string`) quotes a symbol that is not a plain identifier,
    # so "rule #2" came back as "|rule #2|" and matched no label.
    let decl = z3GetAppDecl(s.ctx.raw, z3ToApp(s.ctx.raw, a))
    result[i] = $z3GetSymbolString(s.ctx.raw, z3GetDeclName(s.ctx.raw, decl))
  z3AstVectorDecRef(s.ctx.raw, vec)

proc reasonUnknown*(s: Solver): string {.raises: [].} =
  ## Why the last `check()` returned `csUnknown` (e.g. a resource limit was
  ## hit). Meaningful only after a check that actually returned `csUnknown`.
  $z3SolverGetReasonUnknown(s.ctx.raw, s.handle)

proc toSmtLib2*(s: Solver, name = ""): string {.raises: [Z3Error].} =
  ## The solver's assertions as an SMT-LIB2 benchmark ending in
  ## `(check-sat)`, with `name` as its leading comment. The text is built
  ## the way Z3's Python binding builds `Solver.to_smt2()` (the last
  ## assertion is the formula, the earlier ones the assumptions), so
  ## `fromSmtLib2` on another solver reads back the same problem. It is not
  ## byte-stable across processes: `let` names carry Z3's internal AST ids.
  let vec = z3SolverGetAssertions(s.ctx.raw, s.handle)
  checkError(s.ctx)
  z3AstVectorIncRef(s.ctx.raw, vec)
  let n = int(z3AstVectorSize(s.ctx.raw, vec))
  var assumptions = newSeq[Z3Ast](max(n - 1, 0))
  for i in 0 ..< n - 1:
    assumptions[i] = z3AstVectorGet(s.ctx.raw, vec, cuint(i))
  let formula = if n > 0: z3AstVectorGet(s.ctx.raw, vec, cuint(n - 1)) else: z3MkTrue(s.ctx.raw)
  let text = z3BenchmarkToSmtlibString(s.ctx.raw, name.cstring, "", "unknown", "",
                                       cuint(assumptions.len),
                                       (if assumptions.len > 0: addr assumptions[0] else: nil),
                                       formula)
  # read before the vector is released: the assertions it holds are what the
  # text was printed from
  let err = z3GetErrorCode(s.ctx.raw)
  result = if err == Z3_OK: $text else: ""
  z3AstVectorDecRef(s.ctx.raw, vec)
  checkError(s.ctx)

proc fromSmtLib2*(s: Solver, text: string) {.raises: [Z3Error].} =
  ## Adds the assertions of the SMT-LIB2 script `text` to the solver. A
  ## script Z3 cannot parse raises `Z3Error` (code 4, Z3_PARSER_ERROR) and
  ## adds nothing usable; commands other than declarations and assertions
  ## (`check-sat`, `set-info`) are read and ignored by Z3.
  z3SolverFromString(s.ctx.raw, s.handle, text.cstring)
  checkError(s.ctx)

proc setResourceLimit*(s: Solver, rlimit: uint) {.raises: [].} =
  ## Caps the Z3 "resource units" `check()` may spend before giving up with
  ## `csUnknown`. Unlike a wall-clock timeout, this is deterministic — the
  ## same `rlimit` always spends the same units on the same problem — which
  ## is what makes it usable in a test asserting `csUnknown` reproducibly.
  let p = z3MkParams(s.ctx.raw)
  z3ParamsIncRef(s.ctx.raw, p)
  z3ParamsSetUint(s.ctx.raw, p, z3MkStringSymbol(s.ctx.raw, "rlimit"), cuint(rlimit))
  z3SolverSetParams(s.ctx.raw, s.handle, p)
  z3ParamsDecRef(s.ctx.raw, p)
