# posix_shell_lib

Library of reusable **POSIX sh** functions (files, JSON, terminal, variables, semver), meant to be sourced by other shell scripts.
It is the reference for shell scripting: agents writing scripts elsewhere should use the `posix-shell-lib` skill (`.claude/skills/posix-shell-lib/`), which contains the function index.

## Layout

- `src/<folder>/<file>.sh`: the functions, grouped by domain (`io/`, `script/`, `semver.sh`...).
- `tests/<same path as src>/<function>_test.sh`: one test file per function, using `tests/assert.sh`.
- `release/build.sh`: generates `dist/<version>/` by prefixing every function with its namespace.
- `release/gen_index.sh`: generates the function index (`make docs`).
- `release/install.sh`: end-user installer (downloads the GitHub release into `~/.posix_shell_lib`).

## Commands

- `make tests`: build, generate `tests/config.sh`, run the tests on alpine/debian/ubuntu (Docker).
- `make test-local`: rebuild `dist/` and run the tests locally (fast, no Docker). Tests run against `dist/` (prefixed function names), so never call `sh tests/run_tests.sh` without rebuilding first.
- `make lint`: `shellcheck -s sh` on the lib sources, the installer and the test runners (run in CI with the tests on every PR).
- `make docs`: regenerate `.claude/skills/posix-shell-lib/FUNCTIONS.md`. Run it after adding/changing a function or its header, and commit the result.
- `make build`: package the lib (needs a git tag).

## Conventions

- POSIX sh only (`#!/bin/sh`): no arrays, no `[[ ]]`, no `local`, no bashisms.
- Function variables are prefixed with `__` (no `local` in POSIX sh) to avoid collisions with the caller's variables.
- Every public function has a comment block just above it, in this format (the index is generated from it):
  ```
  ###############################################################################
  # Function: name
  #
  # Description:
  #   One or two sentences.
  #
  # Arguments:
  #   $1 - ...
  #
  # Returns:
  #   ...
  #
  # Example Usage:
  #   ...
  ###############################################################################
  ```
- Functions starting with `__` are private and excluded from the index.
- Error reporting: optional last argument = NAME of a logger function, with a default message otherwise. Error messages go to stderr.
- Exit vs return: "assert" functions (`check_mandatory_*`, `ask_confirmation`) stop the script with `exit 1` on purpose, so a mandatory check cannot be ignored; their header says so in `Returns:`. Every other function returns a non-zero code and never calls `exit`.
- Build: `build.sh` prefixes the functions defined at column 0 (`name() {`) as whole identifiers: every call in the code (but not `$name`, `${name}` or `name=`), and in comments only in call position (start of the comment text, after `$(` or after `:`). So a function name must not be used as a plain word in a string, and functions defined inside another function are not prefixed. The build fails if a generated file has a syntax error (`sh -n`).
- Every new function needs a test in `tests/`.

## Release

Every PR title must start with `[patch]`, `[minor]` or `[major]` (checked by CI). Merging to `main` auto-tags the next version and triggers the GitHub release. Never tag manually.
