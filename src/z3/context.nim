## Z3 context creation, destruction, and error propagation.
##
## Z3's C API reports failures through a per-context error code, not through
## return values: a call that violates a precondition (e.g. a malformed
## numeral string) still returns a pointer, and the caller must check
## `Z3_get_error_code` to find out it is garbage. Left unregistered, Z3's
## default error handler prints a message and calls `exit()` — fatal to the
## whole process, not just the current operation.
##
## This module installs a no-op error handler (which only suppresses that
## `exit()`) and exposes `checkError`, which every other module in this
## package calls after each Z3 operation that can fail. A non-OK code is
## turned into a `Z3Error` here, so failures propagate as Nim exceptions
## instead of being silently produced as unusable AST pointers.

import ./ffi

type
  Z3Error* = object of CatchableError
    code*: int ## Raw Z3_error_code (see `ffi.Z3ErrorCode` for the mapping).

  ContextObj = object
    ctx: Z3ContextPtr

  Z3Context* = ref ContextObj
    ## Owns a Z3 context. `Z3_ast`/`Z3_sort` values created through it live
    ## as long as the context does (see `ffi.nim` — `Z3_mk_context`, not the
    ## `_rc` variant, is used), so callers never manage their lifetime.

proc `=destroy`(o: var ContextObj) =
  if not o.ctx.isNil:
    z3DelContext(o.ctx)

proc z3NoopErrorHandler(c: Z3ContextPtr, e: Z3ErrorCode) {.cdecl.} =
  ## Registered so Z3 calls this instead of its fatal default handler.
  ## Deliberately does nothing: control returns to the Z3 call site, which
  ## returns its (unusable) result to us, and `checkError` raises from there.
  ## Crossing back into Nim via longjmp from a C callback is not attempted —
  ## it would unwind past Nim frames without running their destructors.
  discard

proc newZ3Context*(): Z3Context {.raises: [].} =
  ## Creates a fresh, independent Z3 context with default configuration.
  let cfg = z3MkConfig()
  let ctx = z3MkContext(cfg)
  z3DelConfig(cfg) # Z3_mk_context copies what it needs from cfg (z3_api.h).
  z3SetErrorHandler(ctx, z3NoopErrorHandler)
  result = Z3Context(ctx: ctx)

proc raw*(ctx: Z3Context): Z3ContextPtr {.raises: [].} =
  ## The underlying `Z3_context` pointer, for use by sibling modules in this
  ## package (`sorts`, `terms`, `solver`, `model`). Not meant for callers
  ## outside `nim-z3` — those stay in terms of `Z3Context`/`Term`/`Sort`.
  ctx.ctx

proc checkError*(ctx: Z3Context) {.raises: [Z3Error].} =
  ## Raises `Z3Error` if the last Z3 call on `ctx` failed. Called by every
  ## other module in this package after each fallible Z3 operation — no Z3
  ## error code is ever left unchecked.
  let code = z3GetErrorCode(ctx.raw)
  if code != Z3_OK:
    let msg = $z3GetErrorMsg(ctx.raw, code)
    raise (ref Z3Error)(code: int(code), msg: msg)

proc z3Version*(): string {.raises: [].} =
  ## The linked library's version as `major.minor.build` — the same form
  ## `z3 --version` prints, so a verdict can record which solver decided it
  ## and a pinned version can be compared without parsing the CLI's output.
  ## The revision number is left out because the CLI leaves it out too.
  var major, minor, build, revision: cuint
  z3GetVersion(major, minor, build, revision)
  $major & "." & $minor & "." & $build
