#!/bin/sh
# Tests for src/io/filesystem.sh :: read_file

function_name=read_file
folders="io"
filename="filesystem.sh"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
WORKSPACE_DIR="$SCRIPT_DIR/../../.."
. "$WORKSPACE_DIR/tests/assert.sh"
. "$WORKSPACE_DIR/tests/config.sh"

sub_path="$(get_lib_root_folder)/$(echo "$folders" | tr ' ' '/')/$filename"
. "$WORKSPACE_DIR/$sub_path"

to_concat="$(get_lib_prefix) $folders $(echo "$filename" | sed 's/\.[^.]*$//')"
function_name="$(echo "$to_concat" | tr ' ' '_')__$function_name"
# ---------------------------------------------------------------------------

_tmpdir="$(mktemp -d)"
teardown() { rm -rf "$_tmpdir"; }
trap teardown EXIT

printf "$function_name\n"

# --- callback receives correct total, index and line content
_f="$_tmpdir/data.txt"
printf "alpha\nbeta\ngamma\n" > "$_f"

_got_total=""
_got_lines=""
_got_indices=""
collect() {
    _total="$1"; _idx="$2"; _line="$3"
    _got_total="$_total"
    _got_lines="$_got_lines|$_line"
    _got_indices="$_got_indices|$_idx"
}

$function_name "$_f" collect

assert_eq "total passed to callback"  "3"              "$_got_total"
assert_eq "lines collected"           "|alpha|beta|gamma" "$_got_lines"
assert_eq "indices start at 0"        "|0|1|2"         "$_got_indices"

# --- empty file: callback never called
_f="$_tmpdir/empty.txt"; touch "$_f"
_called=0
noop_cb() { _called=$((_called + 1)); }
$function_name "$_f" noop_cb
assert_eq "empty file: callback not called" "0" "$_called"

# --- missing file: no error, callback not called
_called=0
$function_name "$_tmpdir/no_such.txt" noop_cb
assert_eq "missing file: callback not called" "0" "$_called"

# --- special characters: passed literally, never evaluated
_f="$_tmpdir/special.txt"
_marker="$_tmpdir/injected"
printf '%s\n' "it's \"q\" \$(touch $_marker) \\n \`touch $_marker\`" > "$_f"
_got_lines=""
$function_name "$_f" collect
assert_eq "special characters kept literally" "|it's \"q\" \$(touch $_marker) \\n \`touch $_marker\`" "$_got_lines"
assert_false "line content is not executed" test -e "$_marker"

# --- missing callback: returns 1 (does not exit), error on stderr only
# (run in a child shell: an exit would otherwise stop this test file)
SRC="$WORKSPACE_DIR/$sub_path"
_out=$(sh -c ". \"$SRC\"; $function_name '$_tmpdir/data.txt' no_such_callback; echo \"rc=\$?\"" 2>/dev/null)
assert_eq    "missing callback: returns 1, script keeps running, nothing else on stdout" "rc=1" "$_out"
_err=$(sh -c ". \"$SRC\"; $function_name '$_tmpdir/data.txt' no_such_callback" 2>&1 >/dev/null)
assert_eq    "missing callback: error on stderr" "Error: the provided callback function [no_such_callback] is missing" "$_err"

# --- last line without trailing newline is read, total is consistent
_f="$_tmpdir/nonl.txt"
printf "alpha\nbeta" > "$_f"
_got_lines=""; _got_total=""
$function_name "$_f" collect
assert_eq "last line without newline read" "|alpha|beta" "$_got_lines"
assert_eq "total includes the last line"   "2"           "$_got_total"

assert_summary
