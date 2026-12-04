#!/bin/sh
# Tests for src/io/terminal/menu.sh :: display
# The keys are read from stdin (no terminal: stty is skipped, dd reads the input).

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

# --- selection: keys fed on stdin, the callback gets the key of the chosen item
_items="a=Item A
b=Item B
plain"
_input=$(mktemp)
_run() { # $1 = keys typed; prints what the callbacks print
    printf '%b' "$1" > "$_input"
    # the callbacks print on stderr, apart from the menu (clear may leave no newline)
    sh -c ". \"$SRC\"; cb() { echo \"cb:\$1\" >&2; }; on_exit() { echo on_exit >&2; }
        $function_name \"\$1\" cb on_exit" sh "$_items" < "$_input" 2>&1 >/dev/null | grep -E '^(cb:|on_exit)'
}
assert_eq "Enter selects the first item"            "cb:a"     "$(_run '\n')"
assert_eq "j moves down"                            "cb:b"     "$(_run 'j\n')"
assert_eq "item without = is passed as is"          "cb:plain" "$(_run 'jj\n')"
assert_eq "k from the top wraps to Exit"            "on_exit"  "$(_run 'k\n')"
assert_eq "down arrow moves down"                   "cb:b"     "$(_run '\033[B\n')"

# --- the caller's traps and variables are left untouched
_out=$(sh -c ". \"$SRC\"
    cb() { :; }
    trap 'echo caller_exit_trap' EXIT
    trap 'echo caller_int_trap' INT
    line=L value=V choice=C selected_item=S selected_key=K temp_items=T temp_display=D raw_input=R do_nothing=N opt=O seq1=S1 seq2=S2
    $function_name 'a=A' cb >/dev/null 2>&1
    echo \"\$line \$value \$choice \$selected_item \$selected_key \$temp_items \$temp_display \$raw_input \$do_nothing \$opt \$seq1 \$seq2\"
    trap" < "$_input" 2>/dev/null)
assert_eq "caller variables are not overwritten" "L V C S K T D R N O S1 S2" "$(echo "$_out" | sed -n 1p)"
assert_true "caller EXIT trap is kept" sh -c 'echo "$1" | grep -q caller_exit_trap' sh "$_out"
assert_true "caller INT trap is kept"  sh -c 'echo "$1" | grep -q caller_int_trap' sh "$_out"
rm -f "$_input"

assert_summary
