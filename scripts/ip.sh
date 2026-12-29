#!/usr/bin/env bash

CURRENT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
source "$CURRENT_DIR/helpers.sh"

print_nordvpn_ip() {
    get_nordvpn_status | sed -n -e 's/^IP: \(.*\)/\1/p'
}

print_nordvpn_ip
