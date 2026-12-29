#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export XDG_RUNTIME_DIR="$tmp/runtime dir" XDG_CACHE_HOME="$tmp/cache"
export calls="$tmp/calls" now=100 state='' mock_ttl=''

# Stand in for all external state, including the clock.
date() {
    if [[ -f $XDG_RUNTIME_DIR/clock ]]; then
        cat "$XDG_RUNTIME_DIR/clock"
    else
        printf '%s\n' "$now"
    fi
}
tmux() {
    case "$3" in
        @nordvpn_cache_seconds) echo "${mock_ttl:-}" ;;
        @nordvpn_connected_text) echo "Online" ;;
        @nordvpn_connected_fg_color) echo "blue" ;;
    esac
}
nordvpn() {
    [[ "$*" == status ]] || return 2
    echo call >> "$calls"
    case "${state:-}" in
        error) echo 'Status: Connected'; return 1 ;;
        empty) return 0 ;;
        disconnected) echo 'Status: Disconnected' ;;
        slow) echo 125 > "$XDG_RUNTIME_DIR/clock"; echo 'Status: Connecting' ;;
        *)
            sleep 0.1
            printf '%s\n' '- Status: Connected' 'Hostname: us123.nordvpn.com' \
                'Country: United States' 'City: New York' 'IP: 192.0.2.1'
            ;;
    esac
}
export -f date tmux nordvpn

expect() {
    if [[ "$1" != "$2" ]]; then
        printf 'Expected <%s>, got <%s>\n' "$1" "$2" >&2
        exit 1
    fi
}

# tmux can start all the format commands at once, even on a cold cache.
pids=()
for field in status server country city ip status_color; do
    bash "scripts/$field.sh" > "$tmp/$field" &
    pids+=("$!")
done
for pid in "${pids[@]}"; do
    wait "$pid"
done
expect Online "$(<"$tmp/status")"
expect us123 "$(<"$tmp/server")"
expect 'United States' "$(<"$tmp/country")"
expect 'New York' "$(<"$tmp/city")"
expect 192.0.2.1 "$(<"$tmp/ip")"
expect '#[bg=]#[fg=blue]' "$(<"$tmp/status_color")"
expect 1 "$(wc -l < "$calls")"

export state=disconnected
expect Online "$(now=104 bash scripts/status.sh)"
expect Online "$(mock_ttl=invalid now=104 bash scripts/status.sh)"
expect Disconnected "$(now=105 bash scripts/status.sh)"
expect '' "$(now=105 bash scripts/ip.sh)"
expect 2 "$(wc -l < "$calls")"

# Failed and empty refreshes must not hide the next successful result.
export now=110
expect '' "$(state=error bash scripts/status.sh)"
expect '' "$(state=empty bash scripts/status.sh)"
expect Disconnected "$(bash scripts/status.sh)"
expect 5 "$(wc -l < "$calls")"

expect Disconnected "$(mock_ttl=2 now=112 bash scripts/status.sh)"
expect Disconnected "$(mock_ttl=0 now=112 bash scripts/status.sh)"
expect Disconnected "$(XDG_RUNTIME_DIR="$calls" now=112 bash scripts/status.sh)"
expect 8 "$(wc -l < "$calls")"

# Start the lifetime at completion, even if the CLI takes longer than the TTL.
export now=118
expect Connecting "$(state=slow bash scripts/status.sh)"
expect Connecting "$(bash scripts/status.sh)"
expect 9 "$(wc -l < "$calls")"

# A clock moving backwards must not keep a snapshot fresh indefinitely.
echo 100 > "$XDG_RUNTIME_DIR/clock"
expect Disconnected "$(bash scripts/status.sh)"
expect 10 "$(wc -l < "$calls")"

# Don't cache private connection details in an existing shared directory.
shared="$tmp/other/tmux-nordvpn"
(umask 022; mkdir -p "$shared")
expect Disconnected "$(XDG_RUNTIME_DIR="$tmp/other" bash scripts/status.sh)"
[[ ! -e "$shared/status" ]]
expect 11 "$(wc -l < "$calls")"

# Don't treat a non-regular file as a snapshot.
private="$tmp/private/tmux-nordvpn"
(umask 077; mkdir -p "$private"; mkfifo "$private/status")
expect Disconnected "$(XDG_RUNTIME_DIR="$tmp/private" bash scripts/status.sh)"
expect 12 "$(wc -l < "$calls")"
