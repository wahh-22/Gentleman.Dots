#!/usr/bin/env bash

set -euo pipefail

REPO=$(cd "$(dirname "$0")/../.." && pwd)
PROFILE="$REPO/herdr/profiles/gentleman-blue.toml"
SELECTOR="$REPO/herdr/herdr-theme"
TEMP_ROOT=$(mktemp -d -t herdr-theme-tests.XXXXXX)
trap 'rm -rf "$TEMP_ROOT"' EXIT

HOME_DIR="$TEMP_ROOT/home"
CONFIG_DIR="$HOME_DIR/.config/herdr"
BIN_DIR="$TEMP_ROOT/bin"
HERDR_LOG="$TEMP_ROOT/herdr.log"

fail() {
  printf 'assertion failed: %s\n' "$1" >&2
  exit 1
}

assert_contains() {
  local path=$1
  local expected=$2
  local message=$3
  grep -Fq -- "$expected" "$path" || fail "$message"
}

assert_eq() {
  local expected=$1
  local actual=$2
  local message=$3

  if [ "$expected" != "$actual" ]; then
    printf 'assertion failed: %s\nexpected: %s\nactual: %s\n' "$message" "$expected" "$actual" >&2
    exit 1
  fi
}

assert_active_profile() {
  local theme=$1
  local expected="$TEMP_ROOT/expected-$theme.toml"
  cat "$CONFIG_DIR/config-base.toml" "$CONFIG_DIR/profiles/$theme.toml" > "$expected"
  cmp -s "$expected" "$CONFIG_DIR/config.toml" || fail "$theme must assemble the base config and selected profile"
  [ -f "$CONFIG_DIR/config.toml" ] && [ ! -L "$CONFIG_DIR/config.toml" ] && [ -w "$CONFIG_DIR/config.toml" ] \
    || fail "$theme must leave a regular writable active config"
}

[ -r "$PROFILE" ] || fail 'Gentleman Blue Herdr profile must exist for the fresh default'
assert_contains "$PROFILE" 'panel_bg = "#05070F"' 'Herdr uses the Night City background'
assert_contains "$PROFILE" 'accent = "#347AFF"' 'Herdr uses electric blue as its accent'
assert_contains "$PROFILE" 'text = "#DBE9FF"' 'Herdr uses the Night City foreground'
assert_contains "$PROFILE" 'green = "#4DFF88"' 'Herdr preserves semantic success green'
assert_contains "$PROFILE" 'red = "#FF6B7A"' 'Herdr preserves semantic error red'
assert_contains "$PROFILE" 'sidebar_bg = "#070B1A"' 'Herdr sidebar uses the Night City surface'
assert_contains "$PROFILE" 'active_row_bg = "#10182E"' 'Herdr active row uses the Night City active surface'
assert_contains "$PROFILE" 'selection_bg = "#1C2C54"' 'Herdr selection uses the Night City selection surface'

mkdir -p "$CONFIG_DIR/profiles" "$BIN_DIR"
cp "$REPO/herdr/config-base.toml" "$CONFIG_DIR/config-base.toml"
cp "$REPO/herdr/profiles/"*.toml "$CONFIG_DIR/profiles/"

cat > "$BIN_DIR/herdr" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$*" >> "$HERDR_LOG"
STUB
chmod +x "$BIN_DIR/herdr"

run_selector() {
  HOME="$HOME_DIR" PATH="$BIN_DIR:/usr/bin:/bin" HERDR_LOG="$HERDR_LOG" bash "$SELECTOR" "$@"
}

# A fresh install selects Blue without reloading; repeat activation preserves users' edits.
run_selector --install-default >/dev/null || fail 'The selector must install the fresh default'
assert_active_profile gentleman-blue
printf 'personalized = true\n' > "$TEMP_ROOT/personalized.toml"
cp "$TEMP_ROOT/personalized.toml" "$CONFIG_DIR/config.toml"
run_selector --install-default >/dev/null
cmp -s "$TEMP_ROOT/personalized.toml" "$CONFIG_DIR/config.toml" || fail 'Installation preserves an existing Herdr config byte for byte'
[ ! -e "$HERDR_LOG" ] || fail 'Default installation must not reload the server'

# The actual selector assembles each supported profile and reloads Herdr.
for theme in gentleman gentleman-cute gentleman-blue; do
  run_selector "$theme" >/dev/null
  assert_active_profile "$theme"
done
assert_eq $'server reload-config\nserver reload-config\nserver reload-config' "$(cat "$HERDR_LOG")" 'Every runtime selection reloads Herdr'

# Invalid input fails without replacing the active config.
selector_status=0
run_selector unknown >/dev/null 2>&1 || selector_status=$?
assert_eq '2' "$selector_status" 'Unknown Herdr themes are rejected'
assert_active_profile gentleman-blue

# Home Manager installs the tested script verbatim as an executable command.
hm_wiring=$(HERDR_TEST_REPO="$REPO" nix-instantiate --eval --strict --json --expr '
  let
    repo = builtins.getEnv "HERDR_TEST_REPO";
    config = import (/. + (repo + "/herdr.nix")) {
      lib.hm.dag.entryAfter = after: data: { inherit after data; };
    };
    selector = config.home.file.".local/bin/herdr-theme";
    blue = config.home.file.".config/herdr/profiles/gentleman-blue.toml";
    activation = config.home.activation.installHerdr;
  in
    selector.executable && toString selector.source == repo + "/herdr/herdr-theme"
    && toString blue.source == repo + "/herdr/profiles/gentleman-blue.toml"
    && activation.after == [ "linkGeneration" ]
    && builtins.replaceStrings [ "bash \"$HOME/.local/bin/herdr-theme\" --install-default" ] [ "" ] activation.data != activation.data
')
assert_eq true "$hm_wiring" 'Home Manager installs the tested executable and Blue profile, then invokes the default installer'

printf 'Herdr theme profile tests passed\n'
