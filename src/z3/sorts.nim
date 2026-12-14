## Z3 sorts: Bool, Int, Real, String, and arrays over them.
##
## Sort creation has no documented Z3 error path (z3_api.h does not list a
## failure mode for `Z3_mk_bool_sort`/`Z3_mk_int_sort`/`Z3_mk_real_sort`), so
## these stay `{.raises: [].}` rather than call `checkError` defensively —
## a defensive check here would claim a failure mode this package cannot
## exercise or test.

import ./context
import ./ffi

type
  Sort* = object
    ctx: Z3Context
    handle: Z3Sort

proc raw*(s: Sort): Z3Sort {.raises: [].} =
  s.handle

proc context*(s: Sort): Z3Context {.raises: [].} =
  s.ctx

proc boolSort*(ctx: Z3Context): Sort {.raises: [].} =
  Sort(ctx: ctx, handle: z3MkBoolSort(ctx.raw))

proc intSort*(ctx: Z3Context): Sort {.raises: [].} =
  Sort(ctx: ctx, handle: z3MkIntSort(ctx.raw))

proc realSort*(ctx: Z3Context): Sort {.raises: [].} =
  Sort(ctx: ctx, handle: z3MkRealSort(ctx.raw))

proc stringSort*(ctx: Z3Context): Sort {.raises: [].} =
  ## Unicode strings (Z3's default character encoding). Only equality is
  ## wrapped on terms of this sort; the sequence operations are not.
  Sort(ctx: ctx, handle: z3MkStringSort(ctx.raw))

proc arraySort*(ctx: Z3Context, domain, range: Sort): Sort {.raises: [].} =
  ## Total maps from `domain` to `range`. A constant of this sort read with
  ## `mkSelect` stands for a sequence's contents: the same index always reads
  ## the same value, and nothing else is assumed about it.
  Sort(ctx: ctx, handle: z3MkArraySort(ctx.raw, domain.raw, range.raw))
