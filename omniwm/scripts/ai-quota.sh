#!/bin/bash

# Emit provider/window/integer-used triplets, independently of fetch success.
export PATH="$PATH:/usr/bin:/bin:/opt/homebrew/bin:/usr/local/bin:$HOME/.local/state/nix/profiles/home-manager/home-path/bin:$HOME/.nix-profile/bin"

SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)" || exit 1
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/omniwm"
JQ_BIN="$(command -v jq)" || { printf 'AI quota: jq not found\n' >&2; exit 1; }
PROVIDERS=(claude openai opencode-go)

# Providers have separate locks and timeouts; run them concurrently so a slow
# provider doesn't serialize the other requests. Keep stdout for the triplets.
for provider in "${PROVIDERS[@]}"; do
  (
    if ! /bin/bash "$SCRIPT_DIR/ai-quota-fetch.sh" "$provider" "$@" >/dev/null 2>&1; then
      printf 'AI quota: %s fetch failed (keeping any previous snapshot)\n' "$provider" >&2
    fi
  ) &
done
wait

for provider in "${PROVIDERS[@]}"; do
  snapshot="$CACHE_DIR/ai_quota_${provider}.json"
  [ -f "$snapshot" ] || continue
  second=seven_day
  [ "$provider" = opencode-go ] && second=monthly
  if summary="$("$JQ_BIN" -r --arg provider "$provider" --arg second "$second" '
    .windows as $windows
    | ("five_hour", $second) as $window
    | $windows[$window].used | numbers | select(. >= 0 and . <= 100) | floor
    | "\($provider) \($window) \(.)"
  ' "$snapshot" 2>/dev/null)"; then
    if [ -n "$summary" ]; then
      printf '%s\n' "$summary"
    fi
  else
    printf 'AI quota: could not read %s snapshot\n' "$provider" >&2
  fi
done
