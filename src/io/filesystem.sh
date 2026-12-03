

###############################################################################
# Function: find_unique_file
# 
# Description:
#   This function searches a directory for a file matching a regular
#   expression. If exactly one file matches, the function returns its name.
#   If no files or multiple files match, the function returns an error.
#
# Arguments:
#   $1 : Name of the directory to search in.
#   $2 : Regular expression to filter the files.
#
# Return Values:
#   0 : One file was found and is returned.
#   1 : The specified directory does not exist.
#   2 : No files match the regular expression.
#   3 : Multiple files match the regular expression.
#
# Example Usage:
#   result=$(find_unique_file "/path/to/directory" ".*\.txt$")
#   code=$?
#   if [ $code -eq 0 ]; then
#       echo "File found: $result"
#   else
#       if [ $code -eq 1 ]; then
#           echo "unknown folder"
#       elif [ $code -eq 2 ]; then
#           echo "no matches"
#       elif [ $code -eq 3 ]; then
#           echo "multiple matches"
#       fi
#   fi
#
###############################################################################

find_unique_file() {
    __ERR_MISSING_FOLDER=1
    __ERR_NO_MATCH=2
    __ERR_TO_MANY_MATCHES=3

    __folder="$1"
    __regexp="$2"
    __matches=""
    __count=0
    
    if [ ! -d "$__folder" ]; then
        return $__ERR_MISSING_FOLDER
    fi
    
    # searching files matching regexp
    for __file in "$__folder"/*; do
        if [ -f "$__file" ] && echo "$(basename "$__file")" | grep -q "$__regexp"; then
            __matches="$__file"
            __count=$((__count + 1))
        fi
    done
    
    if [ "$__count" -eq 1 ]; then
        echo "$__matches"
    elif [ "$__count" -eq 0 ]; then
        return $__ERR_NO_MATCH
    else
        return $__ERR_TO_MANY_MATCHES
    fi
}

# Description:
#   Exit with code 1 if the given path is not a regular file.
#
# Arguments:
#   $1 - Path of the file to check
#   $2 - (optional) Name of a function called with the path to log the error;
#        a default message is printed on stderr if absent or not a command
#
# Returns:
#   0 if the file exists, otherwise exits the script with code 1
#   (inside $(...), a pipe or ( ... ) only that subshell exits)
check_mandatory_file() {
    __file_name=$1
    __print_error=$2

    if [ ! -f "$__file_name" ]; then
        if command -v "$__print_error" >/dev/null 2>&1; then
        # if [ -n "$__print_error" ]; then
            "$__print_error" "$__file_name"
        else
            echo "Error: file '$__file_name' not found." >&2
        fi
        exit 1
    fi
}

# Description:
#   Exit with code 1 if the given path is not a directory.
#
# Arguments:
#   $1 - Path of the folder to check
#   $2 - (optional) Name of a function called with the path to log the error;
#        a default message is printed on stderr if absent or not a command
#
# Returns:
#   0 if the folder exists, otherwise exits the script with code 1
#   (inside $(...), a pipe or ( ... ) only that subshell exits)
check_mandatory_folder() {
    __folder_name=$1
    __print_error=$2

    if [ ! -d "$__folder_name" ]; then
        if command -v "$__print_error" >/dev/null 2>&1; then
        # if [ -n "$__print_error" ]; then
            "$__print_error" "$__folder_name"
        else
            echo "Error: folder '$__folder_name' not found." >&2
        fi
        exit 1
    fi
}

# Description:
#   Print the number of lines of a file (0 if missing or no argument).
#   A last line without a trailing newline is counted.
#
# Arguments:
#   $1 - Path of the file
#
# Returns:
#   0 and prints the count on success, 1 if the file is missing
get_file_line_count() {
    if [ -z "$1" ]; then echo "0"; return 1; fi
    if [ ! -f "$1" ]; then echo "0"; return 1; fi

    __count=$(wc -l < "$1" | tr -d ' ')
    # wc -l counts newlines: count a last line that has none
    if [ -n "$(tail -c 1 "$1")" ]; then
        __count=$((__count + 1))
    fi
    echo "$__count"
}

# Description:
#   Read a file line by line and call a callback for each line
#   (a last line without a trailing newline is read too).
#
# Arguments:
#   $1 - Path of the file
#   $2 - Name of the callback, called as: callback <total_lines> <index> <line>
#
# Returns:
#   0, or 1 (error on stderr) if the callback is not a command
read_file() {
    __file_path=$1
    __callback=$2
    
    if ! command -v "$__callback" >/dev/null 2>&1; then
        echo "Error: the provided callback function [$__callback] is missing" >&2
        return 1
    fi

    if [ -f "$__file_path" ]; then
        __total=$(get_file_line_count "$__file_path")
        __index=0
        while IFS= read -r __line || [ -n "$__line" ]; do
            "$__callback" "$__total" "$__index" "$__line"
            __index=$((__index+1))
        done < "$__file_path"
    fi
}
