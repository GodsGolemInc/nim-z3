## Minimal, safe Nim wrapper over the Z3 C API.
##
## `import nim_z3` pulls in context creation, sorts, term construction,
## the solver, and model value extraction — the whole public surface of
## this package. See `README.md` for a worked example and `z3/*.nim` for
## the module each piece actually lives in.

import ./z3/context
import ./z3/sorts
import ./z3/terms
import ./z3/solver
import ./z3/model

export context, sorts, terms, solver, model
