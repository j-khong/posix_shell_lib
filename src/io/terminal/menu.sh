
# USAGE:
# Pass items separated by newlines to preserve spaces in values:
# 
# menu_items="key1=Display Value 1
# key2=Another Display Value
# key3=Third Option with Spaces"
# display "$menu_items" "callback_function" "exit_callback"
#
# - Items can be in "key=value" format where:
#   * key: short identifier passed to callback
#   * value: human-readable text displayed in menu (can contain spaces)
# - Items can also be simple strings without '=' separator
# - Navigation: arrow keys or j/k keys
# - Selection: Enter key
# - An "Exit" option is automatically added
#
# EXAMPLES:
# items="create=Create new file
# edit=Edit existing file  
# delete=Delete selected files"
# display "$items" "my_callback"

# Description:
#   Display an interactive terminal menu (arrows or j/k, Enter) and call a callback with the selected key.
#
# Arguments:
#   $1 - Newline separated items, "key=Display value" or plain strings
#   $2 - Name of the callback, called with the selected key
#   $3 - (optional) Name of the callback called on exit
#
# Returns:
#   1 (error on stderr) if the callback is missing, otherwise the code of the callback called
#
# Notes:
#   - Does not touch the caller's traps, and only sets variables prefixed with __.
#
display() {
    __list_to_display="$1"
    __callback="$2"
    __on_exit_callback="$3"
    
    # Check if callback function exists
    if ! command -v "$__callback" >/dev/null 2>&1; then
        echo "Error: the provided callback function [$__callback] is missing" >&2
        return 1
    fi
    
    # Add exit option first
    __exit_item="exit=🚪 Exit"
    
    # One item per line, empty lines removed
    __items=$(printf '%s\n%s\n' "$__list_to_display" "$__exit_item" | grep -v '^$')
    # Displayed values: everything after the first = (plain strings unchanged)
    __labels=$(printf '%s\n' "$__items" | sed 's/^[^=]*=//')

    __select_option "$__labels"
    __choice=$?
    
    # Get the selected item
    __selected_item=$(printf '%s\n' "$__items" | sed -n "$((__choice + 1))p")
    
    # Extract key from selected item (everything before the first =)
    __selected_key=${__selected_item%%=*}

    if [ "$__selected_item" = "$__exit_item" ]; then
        if command -v "$__on_exit_callback" >/dev/null 2>&1; then
            "$__on_exit_callback"
            return
        fi
        return
    fi

    "$__callback" "$__selected_key"
}

# Menu selection function
# Renders a text based list of options that can be selected by the
# user using up, down and enter keys and returns the chosen option.
#
#   Arguments   : newline separated options, maximum of 256
#   Return value: selected index (0 for the first option, 1 for the second ...)

__select_option() {
    __options="$1"
    __selected=0
    __total=$(printf '%s\n' "$__options" | wc -l | tr -d ' ')
    
    # Save terminal settings
    __old_stty=$(stty -g 2>/dev/null) || __old_stty=""
    
    # Function to display menu
    __display_menu() {
        clear
        echo "Use j/k or arrow keys to navigate, Enter to select:"
        echo ""
        
        __idx=0
        printf '%s\n' "$__options" | while IFS= read -r __opt; do
            if [ $__idx -eq $__selected ]; then
                printf "  > %s < \n" "$__opt"
            else
                printf "    %s\n" "$__opt"
            fi
            __idx=$((__idx + 1))
        done
    }
    
    # Function to read a single character
    # (raw mode only while reading: the terminal is restored after each key,
    # so no trap is needed)
    __read_key() {
        if [ -n "$__old_stty" ]; then
            stty raw -echo 2>/dev/null
        fi
        __key=$(dd bs=1 count=1 2>/dev/null)
        if [ -n "$__old_stty" ]; then
            stty "$__old_stty" 2>/dev/null
        fi
        echo "$__key"
    }
    
    # Main loop
    while true; do
        __display_menu
        
        __key=$(__read_key)
        
        # Handle different key inputs
        case "$__key" in
            # Enter key (newline or carriage return)
            "$(printf '\n')" | "$(printf '\r')" | '')
                break
                ;;
            # 'j' key or down arrow
            'j')
                __selected=$((__selected + 1))
                if [ $__selected -ge $__total ]; then
                    __selected=0
                fi
                ;;
            # 'k' key or up arrow  
            'k')
                __selected=$((__selected - 1))
                if [ $__selected -lt 0 ]; then
                    __selected=$((__total - 1))
                fi
                ;;
            # ESC sequence (arrow keys)
            "$(printf '\033')")
                # Read next two characters for arrow sequence
                __seq1=$(__read_key)
                __seq2=$(__read_key)
                if [ "$__seq1" = "[" ]; then
                    case "$__seq2" in
                        'A') # Up arrow
                            __selected=$((__selected - 1))
                            if [ $__selected -lt 0 ]; then
                                __selected=$((__total - 1))
                            fi
                            ;;
                        'B') # Down arrow
                            __selected=$((__selected + 1))
                            if [ $__selected -ge $__total ]; then
                                __selected=0
                            fi
                            ;;
                    esac
                fi
                ;;
        esac
    done
    
    # Clear screen
    clear
    
    return $__selected
}
