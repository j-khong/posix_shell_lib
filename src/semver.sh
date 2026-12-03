###############################################################################
# Function: is_valid
#
# Description:
#   Check that a string is a valid semantic version
#   (MAJOR.MINOR.PATCH with optional pre-release and build metadata,
#   no leading zero in the numbers)
#
# Arguments:
#   $1 - The version string to validate
#   $2 - (optional) The name of a function used to log the error.
#        If provided and it is a command, it is called with the version
#        as argument; otherwise the default error message is printed on stderr.
#
# Returns:
#   On success:
#       - Returns 0 if the version matches the semver format
#   On failure:
#       - Logs the error (custom function or default message)
#       - Returns 1
#
# Example Usage:
#   is_valid "1.2.3"
#   is_valid "1.2.3" my_log_function
#
# Notes:
#   - POSIX compliant: relies on `grep -E` instead of the bash `[[ =~ ]]`
#     construct so the function stays portable across shells.
###############################################################################
is_valid() {
    __version=$1
    __print_error=$2

    if ! echo "$__version" | grep -Eq '^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-[0-9A-Za-z.-]+)?(\+[0-9A-Za-z.-]+)?$'; then
        if command -v "$__print_error" >/dev/null 2>&1; then
            "$__print_error" "$__version"
        else
            echo "❌ version '$__version' is not a semver format (ex: 1.2.3)" >&2
        fi
        return 1
    fi

    return 0
}

###############################################################################
# Function: calculate_next_version
#
# Description:
#   Calculate the next semantic version for a patch, minor or major bump
#   (a pre-release is bumped to its release: 1.2.3-rc.1 + patch = 1.2.3).
#
# Arguments:
#   $1 - The semver to increment (validated with is_valid)
#   $2 - The versioning option (patch, minor, or major)
#
# Returns:
#   On success:
#       - The calculated next version is printed to the standard output
#   On failure (nothing printed):
#       - Returns error code:
#           1 if the version is not a valid semver
#           2 if the versioning option is incorrect
#
# Example Usage:
#   value=$(calculate_next_version "1.2.3" "minor")
#   code=$?
#   if [ "$code" -eq 0 ]; then
#       echo "next version is $value"
#   else
#       echo "error code $code"
#   fi
#
# Notes:
#   - Same rules as npm semver: a pre-release comes before its release, so
#       1.2.3-rc.1 patch => 1.2.3   1.3.0-rc.1 minor => 1.3.0
#       1.2.3-rc.1 minor => 1.3.0   2.0.0-rc.1 major => 2.0.0
#   - Build metadata (+...) is dropped.
###############################################################################
calculate_next_version() {
    __current_version=$1
    __new_version_type=$2

    is_valid "$__current_version" >/dev/null 2>&1 || return 1

    # MAJOR.MINOR.PATCH and the optional pre-release (build metadata dropped)
    __core="${__current_version%%+*}"
    __pre_release=""
    case "$__core" in
        *-*) __pre_release="${__core#*-}"; __core="${__core%%-*}" ;;
    esac
    __major_digit="${__core%%.*}"
    __patch_digit="${__core##*.}"
    __minor_digit="${__core#*.}"
    __minor_digit="${__minor_digit%.*}"

    case $__new_version_type in
        "patch")
            if [ -z "$__pre_release" ]; then
                __patch_digit=$((__patch_digit + 1))
            fi
        ;;
        "minor")
            if [ -z "$__pre_release" ] || [ "$__patch_digit" -ne 0 ]; then
                __minor_digit=$((__minor_digit + 1))
            fi
            __patch_digit=0
        ;;
        "major")
            if [ -z "$__pre_release" ] || [ "$__minor_digit" -ne 0 ] || [ "$__patch_digit" -ne 0 ]; then
                __major_digit=$((__major_digit + 1))
            fi
            __minor_digit=0
            __patch_digit=0
        ;;
        *)
            return 2
        ;;
    esac

    echo "$__major_digit.$__minor_digit.$__patch_digit"
}
