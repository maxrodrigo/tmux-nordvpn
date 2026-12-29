<p align="center">
    <a href="https://github.com/maxrodrigo/tmux-nordvpn">
        <img src="assets/tmux-nordvpn-logo.png" alt="tmux-nordvpn logo" width="128">
    </a>
    <h3 align="center">NordVPN Tmux Plugin</h3>
    <p align="center">
        Monitor <a href="https://nordvpn.com/">NordVPN</a> connection status from Tmux.
    </p>
    <p align="center">
        <img alt="GitHub" src="https://img.shields.io/github/license/maxrodrigo/tmux-nordvpn">
    </p>
</p>

The post about it: [NordVPN Status in Tmux](https://www.maxrodrigo.com/blog/monitor-nordvpn-status-in-tmux).

## Table of Contents

* [Demo](#demo)
* [Getting Started](#getting-started)
    * [Installation](#installation)
    * [Requirements](#requirements)
* [Usage](#usage)
    * [Supported Format Strings](#supported-format-strings)
    * [Options](#options)
    * [Examples](#examples)
* [Status Update Interval](#status-update-interval)
* [Contributing](#contributing)

## Demo

![tmux-nordvpn demo](assets/demo.svg)

## Getting Started

### Installation

#### Tmux Plugin Manager (recommended)

Add plugin to the list of [TPM](https://github.com/tmux-plugins/tpm) plugins in `.tmux.conf`:

```sh
set -g @plugin 'maxrodrigo/tmux-nordvpn'
```

Hit `prefix + I` to fetch the plugin and source it.

If format strings are added to `status-right`, they should now be visible.

#### Manual Installation

Clone the repository:

```sh
git clone https://github.com/maxrodrigo/tmux-nordvpn ~/.tmux/tmux-nordvpn
```

Add this line to the bottom of `.tmux.conf`:

```txt
run-shell ~/.tmux/tmux-nordvpn/nordvpn.tmux
```

Reload Tmux environment:

```sh
tmux source-file ~/.tmux.conf
```

If format strings are added to `status-right`, they should now be visible.

### Requirements

The plugin relays on the NordVPN native application to pull the current status.
The command line tool is required.

NordVPN setup tutorials: https://support.nordvpn.com/FAQ/Setup-tutorials/

## Usage

Add any of the [supported format strings](#supported-format-strings) to `status-right` or `status-left`.

```sh
set -g status-right 'NordVPN: #{nordvpn_status_color}#{nordvpn_status} (#{nordvpn_country})'
```

### Supported Format Strings

- `#{nordvpn_status}` - connection status.
- `#{nordvpn_server}` - current server.
- `#{nordvpn_country}` - current connection country.
- `#{nordvpn_city}` - current connection city.
- `#{nordvpn_ip}` - current connection IP address.
- `#{nordvpn_status_color}` - change foreground and background color based on the VPN status.

### Options

Here are all available options with their default values.

```sh
@nordvpn_exclude_server_domain true # remove "nordvpn.com" from the server name.
@nordvpn_cache_seconds 5 # seconds to reuse a successful status query (0 disables caching)

@nordvpn_connected_text "Connected" # text to display when connected
@nordvpn_connecting_text "Connecting" # text to display when connecting
@nordvpn_disconnected_text "Disconnected" # text to display when disconnected

@nordvpn_connected_fg_color "green" # foreground color when connected.
@nordvpn_connecting_fg_color "yellow" # foreground color when connecting.
@nordvpn_disconnected_fg_color "red" # foreground color when disconnected.

@nordvpn_connected_bg_color "" # background color when connected.
@nordvpn_connecting_bg_color "" # background color when connecting.
@nordvpn_disconnected_bg_color "" # background color when disconnected.
```

### Examples

```sh
# .tmux.conf
set -g @nordvpn_connected_text "c"
set -g @nordvpn_connecting_text "…"
set -g @nordvpn_disconnected_text "d"

set -g status-left "#[fg=blue]vpn: #{nordvpn_status_color}#{nordvpn_status} #[fg=cyan]#{nordvpn_server}"
```

```sh
# .tmux.conf
set -g @nordvpn_connected_text "Connected to"
set -g @nordvpn_connecting_text "Connecting to"

set -g status-left "NordVPN #{nordvpn_status_color}#{nordvpn_status} #{nordvpn_city}, #{nordvpn_country} [#{nordvpn_ip}]"
```

## Status Update Interval

All format strings share the output of one `nordvpn status` call for five seconds by default.
Tmux checks for updates on its own `status-interval`. The first redraw after the cache
expires fetches a new status. To see changes sooner, adjust both intervals in `.tmux.conf`:

```sh
set -g status-interval 2
set -g @nordvpn_cache_seconds 2
```

Set `@nordvpn_cache_seconds` to `0` to query NordVPN directly for every field.
The cache contains the last status output, including the server and IP when connected.
It lives in `$XDG_RUNTIME_DIR/tmux-nordvpn/status`, falling back to
`$XDG_CACHE_HOME/tmux-nordvpn/status` or `~/.cache/tmux-nordvpn/status` if unset.
Without `flock`, GNU-compatible `stat`, or a private cache directory (mode 700),
the plugin queries NordVPN directly.

## Contributing

Contributions are welcome, and they are greatly appreciated! Every little bit helps, and credit will always be given.

Run `bash tests/cache.sh` to test the format strings with a simulated NordVPN client and Tmux options.

The best way to send feedback is to file an issue at https://github.com/maxrodrigo/tmux-nordvpn/issues
