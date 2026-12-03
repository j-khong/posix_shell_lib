#!/bin/sh
# Tests for src/io/terminal/menu.sh :: display
# Only the non-interactive part (argument checks) is tested.

function_name=display
folders="io terminal"
filename="menu.sh"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
WORKSPACE_DIR="$SCRIPT_DIR/../../../.."
. "$WORKSPACE_DIR/tests/assert.sh"
. "$WORKSPACE_DIR/tests/config.sh"

sub_path="$(get_lib_root_folder)/$(echo "$folders" | tr ' ' '/')/$filename"
SRC="$WORKSPACE_DIR/$sub_path"
. "$SRC"

to_concat="$(get_lib_prefix) $folders $(echo "$filename" | sed 's/\.[^.]*$//')"
function_name="$(echo "$to_concat" | tr ' ' '_')__$function_name"
# ---------------------------------------------------------------------------

printf "$function_name\n"

# --- missing callback: returns 1 (does not exit), error on stderr only
# (run in a child shell: an exit would otherwise stop this test file)
_out=$(sh -c ". \"$SRC\"; $function_name 'a=A' no_such_callback; echo \"rc=\$?\"" 2>/dev/null)
assert_eq "missing callback: returns 1, script keeps running, nothing else on stdout" "rc=1" "$_out"
_err=$(sh -c ". \"$SRC\"; $function_name 'a=A' no_such_callback" 2>&1 >/dev/null)
assert_eq "missing callback: error on stderr" "Error: the provided callback function [no_such_callback] is missing" "$_err"

assert_summary
