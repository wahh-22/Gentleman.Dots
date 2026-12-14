#!/bin/bash

# Emit "provider window used reset_epoch" and "provider fetched_at epoch".
# Use - for an unknown reset; keep summarizing snapshots even if a fetch fails.
# A snapshot older than STALE_AFTER also emits "provider stale reason": the
# last fetch failure (auth, network, ...) or "old" when no failure explains it.
export PATH="$PATH:/usr/bin:/bin:/opt/homebrew/bin:/usr/local/bin:$HOME/.local/state/nix/profiles/home-manager/home-path/bin:$HOME/.nix-profile/bin"

SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)" || exit 1
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/omniwm"
JQ_BIN="$(command -v jq)" || { printf 'AI quota: jq not found\n' >&2; exit 1; }
PROVIDERS=(claude openai opencode-go)
# Three missed five-minute polls before the bar stops trusting a snapshot.
STALE_AFTER=900
NOW="${AI_QUOTA_NOW:-$(date +%s)}"
case "$NOW" in
  ''|*[!0-9]*) NOW="$(date +%s)" ;;
esac
# Leading zeros must not turn the clock into an octal number.
NOW=$((10#$NOW))

# Providers have separate locks and timeouts; run them concurrently so a slow
# provider doesn't serialize the other requests. Keep stdout for the summary.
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
  # Windows each provider reports: OpenCode Go has a weekly limit as well.
  windows='["five_hour","seven_day"]'
  [ "$provider" = opencode-go ] && windows='["five_hour","seven_day","monthly"]'
  # Only a fully valid status file names the reason; anything else is "old".
  if ! status="$("$JQ_BIN" -r 'if type == "object" then .status // empty else empty end' \
      "$CACHE_DIR/ai_quota_${provider}.fetch" 2>/dev/null)"; then
    status=old
  fi
  case "$status" in
    auth|permission|rate_limit|network|service|invalid|no_credentials) ;;
    *) status=old ;;
  esac
  # One read of the snapshot: the stale verdict must describe the readings shown,
  # even if a concurrent fetch replaces the file meanwhile.
  if summary="$("$JQ_BIN" -r --arg provider "$provider" --argjson windows "$windows" \
      --argjson now "$NOW" --argjson after "$STALE_AFTER" --arg status "$status" '
    def epoch: numbers | select(. >= 0 and . == floor);
    ($windows[] as $window
     | .windows[$window] as $quota
     | $quota.used | numbers | select(. >= 0 and . <= 100) | floor
     | "\($provider) \($window) \(.) \(($quota.resets_at | epoch) // "-")"),
    (.fetched_at | epoch | "\($provider) fetched_at \(.)"),
    (([.fetched_at | epoch] | first) as $fetched
     | select($fetched == null or $now - $fetched > $after)
     | "\($provider) stale \($status)")
  ' "$snapshot" 2>/dev/null)"; then
    if [ -n "$summary" ]; then
      printf '%s\n' "$summary"
    fi
  else
    printf 'AI quota: could not read %s snapshot\n' "$provider" >&2
  fi
done
