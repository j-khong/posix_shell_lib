#!/bin/sh
# Tests for src/semver.sh :: calculate_next_version

function_name=calculate_next_version
folders=""
filename="semver.sh"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
WORKSPACE_DIR="$SCRIPT_DIR/../.."
. "$WORKSPACE_DIR/tests/assert.sh"
. "$WORKSPACE_DIR/tests/config.sh"

sub_path="$(get_lib_root_folder)/$(echo "$folders" | tr ' ' '/')/$filename"
. "$WORKSPACE_DIR/$sub_path"

# `tr -s` squeezes the repeated separator produced when `folders` is empty
# (root-level source file), so the prefix stays single-underscored.
to_concat="$(get_lib_prefix) $folders $(echo "$filename" | sed 's/\.[^.]*$//')"
function_name="$(echo "$to_concat" | tr -s ' ' '_')__$function_name"
# ---------------------------------------------------------------------------

printf "$function_name\n"

# --- bumps
assert_eq "patch bump"                    "1.2.4"  "$($function_name "1.2.3" patch)"
assert_eq "minor bump resets patch"       "1.3.0"  "$($function_name "1.2.3" minor)"
assert_eq "major bump resets minor/patch" "2.0.0"  "$($function_name "1.2.3" major)"
assert_eq "multi-digit components"        "10.20.31" "$($function_name "10.20.30" patch)"
assert_eq "from 0.0.0"                    "0.1.0"  "$($function_name "0.0.0" minor)"

# --- errors
assert_exitn "wrong bump type returns 2"      2 $function_name "1.2.3" foo
assert_exitn "empty bump type returns 2"      2 $function_name "1.2.3" ""
assert_exitn "missing component returns 1"    1 $function_name "1.2" patch
assert_exitn "extra component returns 1"      1 $function_name "1.2.3.4" patch
assert_exitn "empty version returns 1"        1 $function_name "" patch
assert_empty "nothing printed on error"         "$($function_name "1.2" patch)"

assert_summary
