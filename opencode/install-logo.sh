#!/usr/bin/env bash
set -euo pipefail

config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/opencode"
plugin="./tui-plugins/gentle-logo"
mkdir -p "$config_dir/$plugin"
config="$config_dir/cli.json"
input="$config"
if [[ ! -e "$config" ]]; then
  input=/dev/null
fi

tmp=$(mktemp "$config_dir/.cli.json.XXXXXX")
trap 'rm -f "$tmp"' EXIT
jq -s --arg plugin "$plugin" '
  (if length == 0 then {} else .[0] end)
  | .plugins = ((.plugins // []) | if index($plugin) == null then . + [$plugin] else . end)
' "$input" > "$tmp"
install -m 644 "$1" "$config_dir/$plugin/tui.tsx"
if ! cmp -s "$tmp" "$config"; then
  mv "$tmp" "$config"
fi
