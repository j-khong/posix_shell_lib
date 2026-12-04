#!/bin/bash


lib_name="$1"
output_dir="$2"

if [ -z "$lib_name" ] || [ -z "$output_dir" ]; then
    echo "Usage: $0 <version_number> <output_dir>"
    exit 1
fi

is_absolute_path() {
    case "$1" in
        /*) return 0 ;;  # Absolute path
        "~"*) return 0 ;;  # Home directory path
        *) return 1 ;;  # Not an absolute path
    esac
}

expand_path() {
    case "$1" in
        "~"*) echo "$HOME${1#\~}" ;;
        *) echo "$1" ;;
    esac
}

# Expand the path first
expanded_dir=$(expand_path "$output_dir")

if is_absolute_path "$expanded_dir"; then
    # echo "output_dir is an absolute path."
    :
else
    echo "output_dir [$expanded_dir] is not an absolute path."
    exit 1
fi

if [ ! -d "$output_dir" ]; then mkdir -p "$output_dir"; fi

process_file() {
    filepath="$1"
    output_dir="$2"
    
    # Extract the relative path and filename without extension
    relative_path="${filepath#/}"
    filename=$(basename -- "$relative_path")
    filename_without_ext="${filename%.sh}"
    version=$(echo "$relative_path" | cut -d'/' -f1)
    no_version=$(echo "$relative_path" | cut -d'/' -f2-)
    # echo "filepath: $filepath"
    # echo "relative_path: $relative_path"
    # echo "filename: $filename"
    # echo "filename_without_ext: $filename_without_ext"
    # echo "version: $version"
    # echo "no_version: $no_version"


    namespace_sep="_"
    namespace_delim="__"
    # namespace_delim="#"
    # Prepare the namespace based on the path
    namespace=$(dirname "$no_version" | tr '/' "$namespace_sep")
    if [ "$namespace" != "." ]; then
        namespace="${namespace}${namespace_sep}${filename_without_ext}"
    else
        namespace="${filename_without_ext}"
    fi
    namespace="posixshell$namespace_sep$namespace"

    # Create the output directory structure
    output_path="$output_dir/$(dirname "$relative_path")"
    mkdir -p "$output_path"

    # Process the file and prefix the functions
    output_file="$output_path/$filename"

    # Prefix the functions defined at the top level of the file (name() { at
    # column 0), as whole identifiers only:
    #   - code: every occurrence, except $name, ${name} and name= (variables)
    #   - comments: only in call position (start of the comment text, after
    #     "$(" or after ":"), so the examples show the installed names while
    #     the descriptive text is left untouched
    echo "#!/bin/sh" > "$output_file"
    awk -v prefix="${namespace}${namespace_delim}" '
        NR == FNR {
            if ($0 ~ /^[a-zA-Z_][a-zA-Z0-9_]*\(\) *\{/) {
                name = $0; sub(/\(.*/, "", name)
                pref[name] = prefix name
            }
            next
        }
        function can_rename(before, after, comment,    last) {
            last = substr(before, length(before), 1)
            if (last ~ /[A-Za-z0-9_$]/ || before ~ /\$\{$/ || after ~ /^=/) return 0
            if (!comment) return 1
            sub(/[ \t]+$/, "", before)
            return before ~ /^[ \t]*#+$/ || before ~ /\$\($/ || before ~ /:$/
        }
        {
            line = $0; out = ""
            comment = (line ~ /^[ \t]*#/)
            while (match(line, /[A-Za-z_][A-Za-z0-9_]*/)) {
                head = substr(line, 1, RSTART - 1)
                word = substr(line, RSTART, RLENGTH)
                line = substr(line, RSTART + RLENGTH)
                if ((word in pref) && can_rename(out head, line, comment)) word = pref[word]
                out = out head word
            }
            print out line
        }
    ' "$filepath" "$filepath" >> "$output_file"
}


source_dir="src"

echo "⚙️ creating workdir..." && \
work_dir=$(mktemp -d) && \
trap 'rm -fr "$work_dir"' EXIT && \
cp -fr "$source_dir" "$work_dir/$lib_name" && \
cd "$work_dir" && \
echo "✅ done" && \

# Export the function to use it in find -exec
export -f process_file && \

# Find and process all .sh files
# cd "$lib_name"
# find . -name "*.sh" -exec bash -c 'process_file "$0" "$1"' {} "$output_dir" \;
echo "⚙️ generating lib..." && \
find "$lib_name" -name "*.sh" -exec bash -c 'process_file "$0" "$1"' {} "$output_dir" \; && \
echo "✅ done" && \

echo "⚙️ generating main import" && \
cd - && \
find ./src -name "*.sh" -exec bash -c 'echo ". \$__install_path/.posix_shell_lib/'$lib_name'/${0/.\/src\//}"'  {} \; > "$output_dir/$lib_name/import.sh" && \
echo "✅ done" && \


echo "⚙️ checking syntax..." && \
for f in $(find "$output_dir/$lib_name" -name "*.sh"); do sh -n "$f" || exit 1; done && \
echo "✅ done" && \

echo "⚙️ cleaning..." && \
rm -fr "$work_dir" && \
echo "✅ done" || { echo '❌ error'; exit 1; }
