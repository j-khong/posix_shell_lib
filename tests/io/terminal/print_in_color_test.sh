#!/bin/sh
# Tests for src/io/terminal.sh :: print_in_color

function_name=print_in_color
folders="io"
filename="terminal.sh"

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

# --- text wrapped in the given color and the reset sequence
assert_eq "color, text, reset" "$(printf '\033[0;32mhello\033[m')" "$($function_name '\033[0;32m' "hello")"

# --- text printed literally (no format or escape interpretation)
assert_eq "special characters kept literally" "$(printf '\033[0;32m%s\033[m' '50% \n $x')" "$($function_name '\033[0;32m' '50% \n $x')"

# --- output ends with a newline
assert_eq "trailing newline" "$(printf '\033[m\n' | od -An -c)" "$($function_name '' "" | tail -c 4 | od -An -c)"

assert_summary
