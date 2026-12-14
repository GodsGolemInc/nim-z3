## Raw C FFI declarations for the Z3 C API (`z3_api.h`, `z3_ast_containers.h`).
##
## This module is intentionally a 1:1 transcription of the header — no
## ownership, no error checking, no Nim-friendly types. Higher-level modules
## in this package (`context`, `sorts`, `terms`, `solver`, `model`) build the
## safe API on top of it. Signatures are copied from the installed header,
## never guessed:
##   /opt/homebrew/opt/z3/include/z3_api.h
##   /opt/homebrew/opt/z3/include/z3_ast_containers.h
## (Z3 5.1.0, Homebrew).
##
## `Z3_mk_context` (not `Z3_mk_context_rc`) is used throughout this package:
## with it, a `Z3_ast`'s lifetime is tied to its context, so no manual
## `Z3_inc_ref`/`Z3_dec_ref` bookkeeping is needed for terms and sorts.
## `Z3_solver` and `Z3_model` remain independently reference-counted and are
## managed explicitly by the higher-level wrappers.

import nim_vendor_lib

const z3Lib = systemDynlib("z3", macosPath = "/opt/homebrew/lib/libz3.dylib")

type
  Z3Config* = pointer
  Z3ContextPtr* = pointer
  Z3SolverPtr* = pointer
  Z3ModelPtr* = pointer
  Z3ParamsPtr* = pointer
  Z3Sort* = pointer
  Z3Ast* = pointer
  Z3Symbol* = pointer
  Z3AstVector* = pointer
  Z3App* = pointer
  Z3FuncDecl* = pointer

  Z3LBool* = cint
    ## Z3_L_FALSE = -1, Z3_L_UNDEF = 0, Z3_L_TRUE = 1

  Z3ErrorCode* = cint
    ## Z3_OK = 0, Z3_SORT_ERROR = 1, Z3_IOB = 2, Z3_INVALID_ARG = 3,
    ## Z3_PARSER_ERROR = 4, Z3_NO_PARSER = 5, Z3_INVALID_PATTERN = 6,
    ## Z3_MEMOUT_FAIL = 7, Z3_FILE_ACCESS_ERROR = 8, Z3_INTERNAL_FATAL = 9,
    ## Z3_INVALID_USAGE = 10, Z3_DEC_REF_ERROR = 11, Z3_EXCEPTION = 12

  Z3ErrorHandler* = proc(c: Z3ContextPtr, e: Z3ErrorCode) {.cdecl.}

const Z3_OK*: Z3ErrorCode = 0

# ── Config / context ─────────────────────────────────────────────────
proc z3MkConfig*(): Z3Config
  {.cdecl, importc: "Z3_mk_config", dynlib: z3Lib.}
proc z3DelConfig*(c: Z3Config)
  {.cdecl, importc: "Z3_del_config", dynlib: z3Lib.}
proc z3SetParamValue*(c: Z3Config, paramId, paramValue: cstring)
  {.cdecl, importc: "Z3_set_param_value", dynlib: z3Lib.}
proc z3MkContext*(c: Z3Config): Z3ContextPtr
  {.cdecl, importc: "Z3_mk_context", dynlib: z3Lib.}
proc z3DelContext*(c: Z3ContextPtr)
  {.cdecl, importc: "Z3_del_context", dynlib: z3Lib.}

# ── Library version ───────────────────────────────────────────────────
proc z3GetVersion*(major, minor, buildNumber, revisionNumber: var cuint)
  {.cdecl, importc: "Z3_get_version", dynlib: z3Lib.}

# ── Error handling ────────────────────────────────────────────────────
proc z3SetErrorHandler*(c: Z3ContextPtr, h: Z3ErrorHandler)
  {.cdecl, importc: "Z3_set_error_handler", dynlib: z3Lib.}
proc z3GetErrorCode*(c: Z3ContextPtr): Z3ErrorCode
  {.cdecl, importc: "Z3_get_error_code", dynlib: z3Lib.}
proc z3GetErrorMsg*(c: Z3ContextPtr, e: Z3ErrorCode): cstring
  {.cdecl, importc: "Z3_get_error_msg", dynlib: z3Lib.}

# ── Sorts / symbols / constants / literals ───────────────────────────
proc z3MkBoolSort*(c: Z3ContextPtr): Z3Sort
  {.cdecl, importc: "Z3_mk_bool_sort", dynlib: z3Lib.}
proc z3MkIntSort*(c: Z3ContextPtr): Z3Sort
  {.cdecl, importc: "Z3_mk_int_sort", dynlib: z3Lib.}
proc z3MkRealSort*(c: Z3ContextPtr): Z3Sort
  {.cdecl, importc: "Z3_mk_real_sort", dynlib: z3Lib.}
proc z3MkStringSymbol*(c: Z3ContextPtr, s: cstring): Z3Symbol
  {.cdecl, importc: "Z3_mk_string_symbol", dynlib: z3Lib.}
proc z3MkConst*(c: Z3ContextPtr, s: Z3Symbol, ty: Z3Sort): Z3Ast
  {.cdecl, importc: "Z3_mk_const", dynlib: z3Lib.}
proc z3MkNumeral*(c: Z3ContextPtr, numeral: cstring, ty: Z3Sort): Z3Ast
  {.cdecl, importc: "Z3_mk_numeral", dynlib: z3Lib.}
proc z3MkTrue*(c: Z3ContextPtr): Z3Ast
  {.cdecl, importc: "Z3_mk_true", dynlib: z3Lib.}
proc z3MkFalse*(c: Z3ContextPtr): Z3Ast
  {.cdecl, importc: "Z3_mk_false", dynlib: z3Lib.}
proc z3IsNumeralAst*(c: Z3ContextPtr, a: Z3Ast): bool
  {.cdecl, importc: "Z3_is_numeral_ast", dynlib: z3Lib.}

# ── Strings ───────────────────────────────────────────────────────────
proc z3MkStringSort*(c: Z3ContextPtr): Z3Sort
  {.cdecl, importc: "Z3_mk_string_sort", dynlib: z3Lib.}
proc z3MkLString*(c: Z3ContextPtr, len: cuint, s: cstring): Z3Ast
  {.cdecl, importc: "Z3_mk_lstring", dynlib: z3Lib.}
proc z3IsString*(c: Z3ContextPtr, s: Z3Ast): bool
  {.cdecl, importc: "Z3_is_string", dynlib: z3Lib.}
proc z3GetString*(c: Z3ContextPtr, s: Z3Ast): cstring
  {.cdecl, importc: "Z3_get_string", dynlib: z3Lib.}

# ── Arrays ────────────────────────────────────────────────────────────
proc z3MkArraySort*(c: Z3ContextPtr, domain, range: Z3Sort): Z3Sort
  {.cdecl, importc: "Z3_mk_array_sort", dynlib: z3Lib.}
proc z3MkSelect*(c: Z3ContextPtr, a, i: Z3Ast): Z3Ast
  {.cdecl, importc: "Z3_mk_select", dynlib: z3Lib.}

# ── Boolean / comparison / arithmetic terms ──────────────────────────
proc z3MkEq*(c: Z3ContextPtr, l, r: Z3Ast): Z3Ast
  {.cdecl, importc: "Z3_mk_eq", dynlib: z3Lib.}
proc z3MkNot*(c: Z3ContextPtr, a: Z3Ast): Z3Ast
  {.cdecl, importc: "Z3_mk_not", dynlib: z3Lib.}
proc z3MkIte*(c: Z3ContextPtr, t1, t2, t3: Z3Ast): Z3Ast
  {.cdecl, importc: "Z3_mk_ite", dynlib: z3Lib.}
proc z3MkImplies*(c: Z3ContextPtr, t1, t2: Z3Ast): Z3Ast
  {.cdecl, importc: "Z3_mk_implies", dynlib: z3Lib.}
proc z3MkAnd*(c: Z3ContextPtr, numArgs: cuint, args: ptr Z3Ast): Z3Ast
  {.cdecl, importc: "Z3_mk_and", dynlib: z3Lib.}
proc z3MkOr*(c: Z3ContextPtr, numArgs: cuint, args: ptr Z3Ast): Z3Ast
  {.cdecl, importc: "Z3_mk_or", dynlib: z3Lib.}
proc z3MkAdd*(c: Z3ContextPtr, numArgs: cuint, args: ptr Z3Ast): Z3Ast
  {.cdecl, importc: "Z3_mk_add", dynlib: z3Lib.}
proc z3MkSub*(c: Z3ContextPtr, numArgs: cuint, args: ptr Z3Ast): Z3Ast
  {.cdecl, importc: "Z3_mk_sub", dynlib: z3Lib.}
proc z3MkMul*(c: Z3ContextPtr, numArgs: cuint, args: ptr Z3Ast): Z3Ast
  {.cdecl, importc: "Z3_mk_mul", dynlib: z3Lib.}
proc z3MkDiv*(c: Z3ContextPtr, arg1, arg2: Z3Ast): Z3Ast
  {.cdecl, importc: "Z3_mk_div", dynlib: z3Lib.}
proc z3MkInt2Real*(c: Z3ContextPtr, t1: Z3Ast): Z3Ast
  {.cdecl, importc: "Z3_mk_int2real", dynlib: z3Lib.}
proc z3MkReal2Int*(c: Z3ContextPtr, t1: Z3Ast): Z3Ast
  {.cdecl, importc: "Z3_mk_real2int", dynlib: z3Lib.}
proc z3MkLt*(c: Z3ContextPtr, t1, t2: Z3Ast): Z3Ast
  {.cdecl, importc: "Z3_mk_lt", dynlib: z3Lib.}
proc z3MkLe*(c: Z3ContextPtr, t1, t2: Z3Ast): Z3Ast
  {.cdecl, importc: "Z3_mk_le", dynlib: z3Lib.}
proc z3MkGt*(c: Z3ContextPtr, t1, t2: Z3Ast): Z3Ast
  {.cdecl, importc: "Z3_mk_gt", dynlib: z3Lib.}
proc z3MkGe*(c: Z3ContextPtr, t1, t2: Z3Ast): Z3Ast
  {.cdecl, importc: "Z3_mk_ge", dynlib: z3Lib.}

# ── Solver ────────────────────────────────────────────────────────────
proc z3MkSolver*(c: Z3ContextPtr): Z3SolverPtr
  {.cdecl, importc: "Z3_mk_solver", dynlib: z3Lib.}
proc z3SolverIncRef*(c: Z3ContextPtr, s: Z3SolverPtr)
  {.cdecl, importc: "Z3_solver_inc_ref", dynlib: z3Lib.}
proc z3SolverDecRef*(c: Z3ContextPtr, s: Z3SolverPtr)
  {.cdecl, importc: "Z3_solver_dec_ref", dynlib: z3Lib.}
proc z3SolverAssert*(c: Z3ContextPtr, s: Z3SolverPtr, a: Z3Ast)
  {.cdecl, importc: "Z3_solver_assert", dynlib: z3Lib.}
proc z3SolverAssertAndTrack*(c: Z3ContextPtr, s: Z3SolverPtr, a, p: Z3Ast)
  {.cdecl, importc: "Z3_solver_assert_and_track", dynlib: z3Lib.}
proc z3SolverCheck*(c: Z3ContextPtr, s: Z3SolverPtr): Z3LBool
  {.cdecl, importc: "Z3_solver_check", dynlib: z3Lib.}
proc z3SolverGetModel*(c: Z3ContextPtr, s: Z3SolverPtr): Z3ModelPtr
  {.cdecl, importc: "Z3_solver_get_model", dynlib: z3Lib.}
proc z3SolverGetUnsatCore*(c: Z3ContextPtr, s: Z3SolverPtr): Z3AstVector
  {.cdecl, importc: "Z3_solver_get_unsat_core", dynlib: z3Lib.}
proc z3SolverGetReasonUnknown*(c: Z3ContextPtr, s: Z3SolverPtr): cstring
  {.cdecl, importc: "Z3_solver_get_reason_unknown", dynlib: z3Lib.}
proc z3SolverSetParams*(c: Z3ContextPtr, s: Z3SolverPtr, p: Z3ParamsPtr)
  {.cdecl, importc: "Z3_solver_set_params", dynlib: z3Lib.}
proc z3SolverGetAssertions*(c: Z3ContextPtr, s: Z3SolverPtr): Z3AstVector
  {.cdecl, importc: "Z3_solver_get_assertions", dynlib: z3Lib.}
proc z3SolverFromString*(c: Z3ContextPtr, s: Z3SolverPtr, str: cstring)
  {.cdecl, importc: "Z3_solver_from_string", dynlib: z3Lib.}
proc z3BenchmarkToSmtlibString*(c: Z3ContextPtr, name, logic, status,
                                attributes: cstring, numAssumptions: cuint,
                                assumptions: ptr Z3Ast, formula: Z3Ast): cstring
  {.cdecl, importc: "Z3_benchmark_to_smtlib_string", dynlib: z3Lib.}

# ── Params ────────────────────────────────────────────────────────────
proc z3MkParams*(c: Z3ContextPtr): Z3ParamsPtr
  {.cdecl, importc: "Z3_mk_params", dynlib: z3Lib.}
proc z3ParamsIncRef*(c: Z3ContextPtr, p: Z3ParamsPtr)
  {.cdecl, importc: "Z3_params_inc_ref", dynlib: z3Lib.}
proc z3ParamsDecRef*(c: Z3ContextPtr, p: Z3ParamsPtr)
  {.cdecl, importc: "Z3_params_dec_ref", dynlib: z3Lib.}
proc z3ParamsSetUint*(c: Z3ContextPtr, p: Z3ParamsPtr, k: Z3Symbol, v: cuint)
  {.cdecl, importc: "Z3_params_set_uint", dynlib: z3Lib.}

# ── Model ─────────────────────────────────────────────────────────────
proc z3ModelIncRef*(c: Z3ContextPtr, m: Z3ModelPtr)
  {.cdecl, importc: "Z3_model_inc_ref", dynlib: z3Lib.}
proc z3ModelDecRef*(c: Z3ContextPtr, m: Z3ModelPtr)
  {.cdecl, importc: "Z3_model_dec_ref", dynlib: z3Lib.}
proc z3ModelEval*(c: Z3ContextPtr, m: Z3ModelPtr, t: Z3Ast,
                   modelCompletion: bool, v: ptr Z3Ast): bool
  {.cdecl, importc: "Z3_model_eval", dynlib: z3Lib.}
proc z3GetNumeralString*(c: Z3ContextPtr, a: Z3Ast): cstring
  {.cdecl, importc: "Z3_get_numeral_string", dynlib: z3Lib.}
proc z3GetBoolValue*(c: Z3ContextPtr, a: Z3Ast): Z3LBool
  {.cdecl, importc: "Z3_get_bool_value", dynlib: z3Lib.}
proc z3ModelGetNumConsts*(c: Z3ContextPtr, m: Z3ModelPtr): cuint
  {.cdecl, importc: "Z3_model_get_num_consts", dynlib: z3Lib.}
proc z3ModelGetConstDecl*(c: Z3ContextPtr, m: Z3ModelPtr, i: cuint): Z3FuncDecl
  {.cdecl, importc: "Z3_model_get_const_decl", dynlib: z3Lib.}
proc z3ModelGetConstInterp*(c: Z3ContextPtr, m: Z3ModelPtr, a: Z3FuncDecl): Z3Ast
  {.cdecl, importc: "Z3_model_get_const_interp", dynlib: z3Lib.}
proc z3AstToString*(c: Z3ContextPtr, a: Z3Ast): cstring
  {.cdecl, importc: "Z3_ast_to_string", dynlib: z3Lib.}
proc z3ToApp*(c: Z3ContextPtr, a: Z3Ast): Z3App
  {.cdecl, importc: "Z3_to_app", dynlib: z3Lib.}
proc z3GetAppDecl*(c: Z3ContextPtr, a: Z3App): Z3FuncDecl
  {.cdecl, importc: "Z3_get_app_decl", dynlib: z3Lib.}
proc z3GetDeclName*(c: Z3ContextPtr, d: Z3FuncDecl): Z3Symbol
  {.cdecl, importc: "Z3_get_decl_name", dynlib: z3Lib.}
proc z3GetSymbolString*(c: Z3ContextPtr, s: Z3Symbol): cstring
  {.cdecl, importc: "Z3_get_symbol_string", dynlib: z3Lib.}

# ── AST vectors (used for the unsat core) ────────────────────────────
proc z3AstVectorIncRef*(c: Z3ContextPtr, v: Z3AstVector)
  {.cdecl, importc: "Z3_ast_vector_inc_ref", dynlib: z3Lib.}
proc z3AstVectorDecRef*(c: Z3ContextPtr, v: Z3AstVector)
  {.cdecl, importc: "Z3_ast_vector_dec_ref", dynlib: z3Lib.}
proc z3AstVectorSize*(c: Z3ContextPtr, v: Z3AstVector): cuint
  {.cdecl, importc: "Z3_ast_vector_size", dynlib: z3Lib.}
proc z3AstVectorGet*(c: Z3ContextPtr, v: Z3AstVector, i: cuint): Z3Ast
  {.cdecl, importc: "Z3_ast_vector_get", dynlib: z3Lib.}
