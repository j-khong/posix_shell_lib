#!/bin/sh
# Tests for src/script/variable.sh :: get_input_variables

function_name=get_input_variables
folders="script"
filename="variable.sh"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
WORKSPACE_DIR="$SCRIPT_DIR/../../.."
. "$WORKSPACE_DIR/tests/assert.sh"
. "$WORKSPACE_DIR/tests/config.sh"

sub_path="$(get_lib_root_folder)/$(echo "$folders" | tr ' ' '/')/$filename"
. "$WORKSPACE_DIR/$sub_path"

to_concat="$(get_lib_prefix) $folders $(echo "$filename" | sed 's/\.[^.]*$//')"
function_name="$(echo "$to_concat" | tr ' ' '_')__$function_name"
# ---------------------------------------------------------------------------

printf "$function_name\n"

# --- all values provided
$function_name "a b c" "foo" "bar" "baz"
assert_eq "first variable set"   "foo" "$a"
assert_eq "second variable set"  "bar" "$b"
assert_eq "third variable set"   "baz" "$c"

# --- single variable
$function_name "x" "hello"
assert_eq "single variable set" "hello" "$x"

# --- fewer args than variable names → remaining vars set to empty
$function_name "p q" "only_one"
assert_eq    "provided arg assigned" "only_one" "$p"
assert_empty "missing arg is empty"  "$q"

# --- value with spaces (passed as single quoted arg)
$function_name "msg" "hello world"
assert_eq "value with spaces" "hello world" "$msg"

# --- value with shell syntax: assigned literally
$function_name "v" '$(echo PWNED) `echo x` "q"'
assert_eq "value assigned literally" '$(echo PWNED) `echo x` "q"' "$v"

# --- invalid variable name: returns 1, nothing assigned, never evaluated
_marker="$(mktemp -u)"
ok="old"
assert_exitn "invalid variable name returns 1" 1 $function_name "ok a;:>$_marker;b" "new"
assert_eq    "nothing assigned on invalid name" "old" "$ok"
assert_false "invalid variable name is not executed" test -e "$_marker"

assert_summary
