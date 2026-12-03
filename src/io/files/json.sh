###############################################################################
# Function: set_json_value
#
# Description:
#   Updates the string value of a key in a flat JSON file
#   ("key": "value" pairs only, see Notes).
#
# Arguments:
#   $1 - Path to the JSON file where the key-value pair should be updated.
#   $2 - The key whose value needs to be updated.
#   $3 - The new value to be set for the key.
#
# Returns:
#   On success:
#       - Updates the JSON file in place, returns 0
#   On failure (file left unchanged):
#       - Returns error code:
#           1 if the file does not exist or cannot be updated
#           2 if the key is not found with a string value
#           3 if the key is found several times
#           4 if the key or the value contains a double quote, a backslash
#             or a newline (they would need JSON escaping)
#
# Example Usage:
#   set_json_value "config.json" "username" "new_user"
#   code=$?
#   if [ "$code" -eq 0 ]; then
#       echo "Update successful"
#   else
#       echo "Error code $code"
#   fi
#
# Notes:
#   - Only for simple JSON: the key must appear once in the file, with a
#     string value ("key": "value"). Numbers, booleans, null, arrays and
#     objects are not supported, nor is adding a missing key.
#   - A backup of the original file is created with a `.bak` extension before
#     updating, and removed if the update is successful.
###############################################################################
set_json_value() {
    __json_file="$1"
    __key="$2"
    __value="$3"

    if [ ! -f "$__json_file" ]; then
        return 1
    fi

    case "$__key$__value" in
        *'"'* | *'\'* | *'
'*) return 4 ;;
    esac

    # escape the regex special characters of the key (and / for sed)
    __grep_key=$(printf '%s' "$__key" | sed 's/[*.[^$]/\\&/g')
    __sed_key=$(printf '%s' "$__key" | sed 's/[*.[^$/]/\\&/g')

    __count=$(grep -o "\"$__grep_key\" *: *\"[^\"]*\"" "$__json_file" | wc -l | tr -d ' ')
    if [ "$__count" -eq 0 ]; then
        return 2
    elif [ "$__count" -gt 1 ]; then
        return 3
    fi

    # escape the characters special in a sed replacement
    __escaped_value=$(printf '%s' "$__value" | sed 's/[/&]/\\&/g')

    if sed -i.bak -e "s/\(\"$__sed_key\" *: *\"\)[^\"]*\"/\1$__escaped_value\"/" "$__json_file"; then
        rm -f "$__json_file.bak"
    else
        return 1
    fi
}

###############################################################################
# Function: extract_json_value
#
# Description:
#   Extracts the string value of a key from a flat JSON file
#   ("key": "value" pairs only, see Notes).
#
# Arguments:
#   $1 - The path to the JSON file to be read.
#   $2 - The key whose value should be extracted from the JSON file.
#
# Returns:
#   On success:
#       - Prints the value associated with the specified key.
#       - Returns 0.
#   On failure (nothing printed):
#       - Returns error code:
#           1 if the file does not exist.
#           2 if the key is not found, has no string value or an empty one.
#           3 if the key is found several times.
#
# Example Usage:
#   value=$(extract_json_value "data.json" "username")
#   code=$?
#   if [ "$code" -eq 0 ]; then
#       echo "Username: $value"
#   else
#       echo "Failed to retrieve the username."
#   fi
#
# Notes:
#   - Only for simple JSON: the key must appear once in the file, with a
#     string value ("key": "value") that contains no escaped quote.
#     Numbers, booleans, null, arrays and objects are not supported.
#   - Use jq for anything more complex.
###############################################################################
extract_json_value() {
    __json_file="$1"
    __key="$2"

    # Check if the file exists
    if [ ! -f "$__json_file" ]; then
        return 1
    fi

    # escape the regex special characters of the key
    __grep_key=$(printf '%s' "$__key" | sed 's/[*.[^$]/\\&/g')

    __matches=$(grep -o "\"$__grep_key\" *: *\"[^\"]*\"" "$__json_file")
    if [ -z "$__matches" ]; then
        return 2
    fi
    if [ "$(printf '%s\n' "$__matches" | wc -l | tr -d ' ')" -gt 1 ]; then
        return 3
    fi

    # keep what is between the quotes after the colon
    __value=$(printf '%s' "$__matches" | sed 's/^"[^"]*" *: *"//; s/"$//')

    # Check if the value is empty
    if [ -z "$__value" ]; then
        return 2
    fi

    # Return the value
    echo "$__value"
}
