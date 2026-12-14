## Aggregate runner. `include` is used (not `import`) so each test file's
## `suite` blocks register into this single binary — `import` would trigger
## a spurious "imported and not used" warning because the suite registration
## is a side effect the Nim compiler does not see as a symbol use
include ./test_context
include ./test_sat_unsat
include ./test_model_values
include ./test_unsat_core
include ./test_errors
include ./test_unknown
include ./test_div
include ./test_real
include ./test_array
include ./test_lifetime
include ./test_strings_smtlib
