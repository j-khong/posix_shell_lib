#!/bin/sh
# Tests for src/io/terminal.sh :: ask_confirmation

function_name=ask_confirmation
folders="io"
filename="terminal.sh"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
WORKSPACE_DIR="$SCRIPT_DIR/../../.."
. "$WORKSPACE_DIR/tests/assert.sh"
. "$WORKSPACE_DIR/tests/config.sh"

sub_path="$(get_lib_root_folder)/$(echo "$folders" | tr ' ' '/')/$filename"
SRC="$WORKSPACE_DIR/$sub_path"
. "$SRC"

to_concat="$(get_lib_prefix) $folders $(echo "$filename" | sed 's/\.[^.]*$//')"
function_name="$(echo "$to_concat" | tr ' ' '_')__$function_name"
# ---------------------------------------------------------------------------

printf "$function_name\n"

# stdin is redirected (not piped) so the function runs in the current shell
# and its exit really stops the script.

# --- right answer: script continues
assert_exitn "right answer continues" \
    0  sh -c ". \"$SRC\"; $function_name yes <<EOI
yes
EOI
exit 0"

# --- wrong answer: script exits 1
assert_exitn "wrong answer exits 1" \
    1  sh -c ". \"$SRC\"; $function_name yes <<EOI
nope
EOI
exit 0"

# --- empty answer: script exits 1
assert_exitn "empty answer exits 1" \
    1  sh -c ". \"$SRC\"; $function_name yes </dev/null; exit 0"

# --- custom print_header receives the string literally, never evaluated
_marker="$(mktemp -u)"
_out=$(sh -c ". \"$SRC\"
       my_header() { printf '%s' \"\$1\"; }
       $function_name '\$(touch $_marker)' my_header <<EOI
nope
EOI
")
assert_eq    "print_header gets the string literally" "\$(touch $_marker)" "$_out"
assert_false "confirm string is not executed" test -e "$_marker"

# --- "exiting..." goes to stderr, not stdout
_out=$(sh -c ". \"$SRC\"; $function_name yes </dev/null" 2>/dev/null)
assert_eq    "exiting message not on stdout" "0" "$(printf '%s\n' "$_out" | grep -c exiting)"
_err=$(sh -c ". \"$SRC\"; $function_name yes </dev/null" 2>&1 >/dev/null)
assert_eq    "exiting message on stderr" "exiting..." "$_err"

assert_summary
