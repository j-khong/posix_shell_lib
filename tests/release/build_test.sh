#!/bin/sh
# Tests for release/build.sh: function names are prefixed as whole
# identifiers in the code, and only in call position in the comments.

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
WORKSPACE_DIR="$SCRIPT_DIR/../.."
. "$WORKSPACE_DIR/tests/assert.sh"

printf "release/build.sh\n"

# build.sh is a bash script (not part of the lib): skip where bash is missing
if ! command -v bash > /dev/null 2>&1; then
    printf "  SKIP  bash not available\n"
    assert_summary
    exit
fi

_tmpdir="$(mktemp -d)"
teardown() { rm -rf "$_tmpdir"; }
trap teardown EXIT

mkdir -p "$_tmpdir/src/a"
cat > "$_tmpdir/src/a/b.sh" <<'EOI'
# Function: foo
#   foo "x"
#   v=$(foo)
# Description: calls foo internally
foo() {
    echo foo
}
foo_bar() {
    __foo_x=1; foo_var="$foo"; foo=1; echo "${foo}"
    foo && foo_bar
}
EOI

(cd "$_tmpdir" && bash "$WORKSPACE_DIR/release/build.sh" v1 "$_tmpdir/out" > /dev/null 2>&1)
assert_eq "build succeeds" "0" "$?"

_out="$_tmpdir/out/v1/a/b.sh"
_line() { sed -n "$1p" "$_out"; }

assert_eq "shebang added"                    '#!/bin/sh'                                    "$(_line 1)"
assert_eq "comment: Function: prefixed"      '# Function: posixshell_a_b__foo'              "$(_line 2)"
assert_eq "comment: call at start prefixed"  '#   posixshell_a_b__foo "x"'                  "$(_line 3)"
assert_eq "comment: call in \$( ) prefixed"  '#   v=$(posixshell_a_b__foo)'                 "$(_line 4)"
assert_eq "comment: text left untouched"     '# Description: calls foo internally'          "$(_line 5)"
assert_eq "definition prefixed"              'posixshell_a_b__foo() {'                      "$(_line 6)"
assert_eq "longer name prefixed as a whole"  'posixshell_a_b__foo_bar() {'                  "$(_line 9)"
assert_eq "variables and substrings intact"  '    __foo_x=1; foo_var="$foo"; foo=1; echo "${foo}"' "$(_line 10)"
assert_eq "calls prefixed"                   '    posixshell_a_b__foo && posixshell_a_b__foo_bar' "$(_line 11)"

# --- a syntax error in a source file fails the build
printf 'broken() {\n' > "$_tmpdir/src/a/broken.sh"
(cd "$_tmpdir" && bash "$WORKSPACE_DIR/release/build.sh" v2 "$_tmpdir/out" > /dev/null 2>&1)
assert_eq "syntax error fails the build" "1" "$?"

assert_summary
