#!/bin/sh
# Tests for src/io/files/json.sh :: extract_json_value

function_name=extract_json_value
folders="io files"
filename="json.sh"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
WORKSPACE_DIR="$SCRIPT_DIR/../../../.."
. "$WORKSPACE_DIR/tests/assert.sh"
. "$WORKSPACE_DIR/tests/config.sh"

sub_path="$(get_lib_root_folder)/$(echo "$folders" | tr ' ' '/')/$filename"
. "$WORKSPACE_DIR/$sub_path"

to_concat="$(get_lib_prefix) $folders $(echo "$filename" | sed 's/\.[^.]*$//')"
function_name="$(echo "$to_concat" | tr ' ' '_')__$function_name"
# ---------------------------------------------------------------------------

# ---------------------------------------------------------------------------
# Fixture helpers
# ---------------------------------------------------------------------------

_tmpdir="$(mktemp -d)"
_json="$_tmpdir/test.json"

teardown() { rm -rf "$_tmpdir"; }
trap teardown EXIT

cat > "$_json" <<'EOF'
{
    "username": "alice",
    "host": "localhost",
    "port": "8080",
    "path": "some/nested/path",
    "special": "hello & world"
}
EOF

printf "$function_name\n"

# --- success cases
assert_eq    "first key"              "alice"            "$($function_name "$_json" "username")"
assert_eq    "middle key"             "localhost"        "$($function_name "$_json" "host")"
assert_eq    "numeric-string value"   "8080"             "$($function_name "$_json" "port")"
assert_eq    "value with slashes"     "some/nested/path" "$($function_name "$_json" "path")"

# --- exit codes
assert_exitn "existing key exits 0"   0  $function_name "$_json" "username"
assert_exitn "missing key exits 2"    2  $function_name "$_json" "nonexistent"
assert_exitn "missing file exits 1"   1  $function_name "/no/such/file.json" "key"

# --- spacing around the colon
printf '{"a":"x", "b" : "y"}\n' > "$_tmpdir/spacing.json"
assert_eq    "no space around colon"   "x" "$($function_name "$_tmpdir/spacing.json" "a")"
assert_eq    "spaces around colon"     "y" "$($function_name "$_tmpdir/spacing.json" "b")"

# --- key found several times (e.g. nested): error, nothing printed
printf '{"a": "x", "nested": {"a": "y"}}\n' > "$_tmpdir/dup.json"
assert_exitn "duplicate key returns 3" 3 $function_name "$_tmpdir/dup.json" "a"
assert_empty "duplicate key prints nothing" "$($function_name "$_tmpdir/dup.json" "a")"

# --- regex characters in the key are literal
printf '{"axb": "wrong", "a.b": "right", "c*": "star"}\n' > "$_tmpdir/regex.json"
assert_eq    "dot in key is literal"   "right" "$($function_name "$_tmpdir/regex.json" "a.b")"
assert_eq    "star in key is literal"  "star"  "$($function_name "$_tmpdir/regex.json" "c*")"
assert_exitn "regex key does not match other keys" 2 $function_name "$_tmpdir/regex.json" "a.*"

# --- non-string values are not supported
printf '{"n": 3, "t": true}\n' > "$_tmpdir/types.json"
assert_exitn "number value returns 2"  2 $function_name "$_tmpdir/types.json" "n"
assert_exitn "boolean value returns 2" 2 $function_name "$_tmpdir/types.json" "t"

assert_summary
