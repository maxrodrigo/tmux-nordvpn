#!/usr/bin/env bash

CURRENT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
source "$CURRENT_DIR/helpers.sh"

print_nordvpn_city() {
    get_nordvpn_status | sed -n -e 's/^City: \(.*\)/\1/p'
}

print_nordvpn_city
