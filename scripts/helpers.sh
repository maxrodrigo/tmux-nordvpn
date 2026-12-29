get_tmux_option() {
    local option=$1
    local default_value=$2
    local option_value
    option_value=$(tmux show-option -gqv "$option")

    if [[ -z "$option_value" ]]; then
        echo "$default_value"
    else
        echo "$option_value"
    fi
}

set_tmux_option() {
    local option=$1
    local value=$2
    tmux set-option -gq "$option" "$value"
}

# tmux starts a separate process for each format string. Lock the file before
# checking its timestamp so even concurrent starts share one status query.
get_nordvpn_status() (
    local ttl root dir timestamp current status
    ttl=$(get_tmux_option "@nordvpn_cache_seconds" 5)
    [[ $ttl =~ ^[0-9]{1,9}$ ]] || ttl=5
    root=${XDG_RUNTIME_DIR:-${XDG_CACHE_HOME:-${HOME:+$HOME/.cache}}}
    dir="$root/tmux-nordvpn"

    # Keep the IP and server private. The subshell releases the lock on exit.
    umask 077
    if (( 10#$ttl == 0 )) || [[ $root != /* ]] || ! command -v flock >/dev/null ||
        ! { [[ -d $dir ]] || mkdir -p "$dir"; } 2>/dev/null ||
        [[ ! -O $dir || -L $dir || -L $dir/status ]] ||
        [[ $(stat -c %a "$dir" 2>/dev/null) != 700 ]] ||
        [[ -e $dir/status && ( ! -f $dir/status || ! -O $dir/status ) ]] ||
        ! { exec 9<>"$dir/status"; } 2>/dev/null ||
        ! flock 9 2>/dev/null; then
        nordvpn status
        return
    fi

    if IFS= read -r timestamp <&9 && [[ $timestamp =~ ^[0-9]{1,12}$ ]]; then
        current=$(date +%s)
        if (( current >= 10#$timestamp && current - 10#$timestamp < 10#$ttl )); then
            cat <&9
            return
        fi
    fi

    status=$(nordvpn status) || return
    [[ -n $status ]] || return
    printf '%s\n' "$(date +%s)" "$status" > "$dir/status"
    printf '%s\n' "$status"
)
