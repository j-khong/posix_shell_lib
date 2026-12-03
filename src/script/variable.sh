# returns 0 if $1 is a valid shell variable name, 1 otherwise
# (guards the eval used to read/write a variable by its name)
__is_var_name() {
    case "$1" in
        ''|[0-9]*|*[!A-Za-z0-9_]*) return 1 ;;
    esac
    return 0
}

# Description:
#   Exit with code 1 if one of the listed variables is empty or unset
#   (an invalid variable name is treated as unset).
#
# Arguments:
#   $1 - Space separated list of variable names
#   $2 - (optional) Name of a function called with the variable name to log the error;
#        a default message is printed on stderr if absent or not a command
#
# Returns:
#   0 if all variables are set, otherwise exits the script with code 1
#   (inside $(...), a pipe or ( ... ) only that subshell exits)
check_mandatory_variables() {
    __variables="$1"
    __print_error=$2
    
    # sets our own IFS and restore it afterwards
    __old_ifs=$IFS
    IFS=' '
    for __var in $__variables; do
        __value=""
        __is_var_name "$__var" && eval "__value=\${$__var}"
        if [ -z "$__value" ]; then
            if command -v "$__print_error" >/dev/null 2>&1; then
                "$__print_error" "$__var"
            else
                echo "Error: variable '$__var' is empty or not set." >&2
            fi
            IFS=$__old_ifs
            exit 1
        fi
    done
    IFS=$__old_ifs
}

# Description:
#   Initialize variables from the positional arguments of a script.
#
# Arguments:
#   $1 - Space separated list of variable names
#   $@ - The values, in the same order
#
# Returns:
#   0, or 1 (error on stderr, nothing assigned) if a name is not a valid variable name
#
# usage : get_input_variables "arg1 arg2 arg3" "$@"
# let's say you have a script with 3 args
# => script.sh arg1 arg2 arg3
# then in your script do
# input_var_list="arg1 arg2 arg3"
# get_input_variables "$input_var_list" "$@"
# this will intialize variables arg1 arg2 arg3 with their respective values
# if all input values must be provided, you can check that with
# check_mandatory_variables "$input_var_list"
get_input_variables() {
    __var_names="$1" # List of variable names in a single string (e.g., "var1 var2 var3")
    shift          # Shift to start processing arguments from $1 onwards
    for __var_name in $__var_names; do
        if ! __is_var_name "$__var_name"; then
            echo "Error: invalid variable name '$__var_name'" >&2
            return 1
        fi
    done
    # Convert the variable names into a list and iterate over them
    for __var_name in $__var_names; do
        eval "$__var_name=\${1:-}" # Assign each argument to a corresponding variable
        [ $# -gt 0 ] && shift     # Move to the next argument only if one exists
    done
}


# Description:
#   Return 0 if the argument is a non-negative integer, 1 otherwise.
#
# Arguments:
#   $1 - The value to test
is_number() {
    case "$1" in
    '' | *[!0-9]*) return 1 ;; # Not a number
    *) return 0 ;;             # Is a number
    esac
}

# Description:
#   Set a variable to a value only if that value is an integer greater than 0.
#
# Arguments:
#   $1 - Name of the variable to set
#   $2 - The optional value
#
# Returns:
#   0, or 1 if $1 is not a valid variable name
set_optional_positive_value() {
    __var_to_set_name=$1
    __optional_value=$2

    __is_var_name "$__var_to_set_name" || return 1

    if [ ! -z "$__optional_value" ] && is_number "$__optional_value" && [ "$__optional_value" -gt 0 ]; then
        eval "$__var_to_set_name=\$__optional_value"
    fi

}
