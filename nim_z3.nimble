# Package

version       = "0.1.0"
author        = "Gods & Golem, Inc"
description   = "Minimal, safe Nim wrapper over the Z3 C API (context/solver/model, linear arithmetic, unsat cores)."
license       = "Apache-2.0"
srcDir        = "src"

# Dependencies
requires "nim >= 2.0.0"
# src/z3/ffi.nim resolves the Z3 library through nim-vendor-lib, which is not on the nimble
# registry: nim.cfg looks for it beside this repository.

# Tasks
import std/os  # extractFilename

proc testFiles(dir: string): seq[string] =
  # Chosen by file name, not by looking for "/test_" in the path. `listFiles`
  # returns paths with the separator of the OS, so on Windows the path holds
  # "\test_", the substring never matched, and `nimble test` ran nothing and
  # exited 0. A directory that yields no test stops the task: an empty result
  # means the discovery is wrong, and that must not pass for a green run.
  for f in listFiles(dir):
    let name = extractFilename(f)
    if name.startsWith("test_") and name.endsWith(".nim"):
      result.add f
  if result.len == 0:
    raise newException(OSError, "no test_*.nim found under " & dir)

task test, "Run every test":
  for f in testFiles("tests"):
    exec "nim c -r --hints:off " & f
