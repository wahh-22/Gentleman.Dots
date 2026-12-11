{ lib, pkgs, ... }:

# Gentle Shell Desktop (GPUI): Herdr-style keymap (gentle-shell/keymap.json).
# Leader = ctrl-a (Herdr's prefix; press it twice to send ctrl-a to a terminal).
# Defaults that already match Herdr stay: h j k l focus, v split right, x close
# pane, z zoom, n / p next / previous tab, 1..9 go to tab, b sidebar. Added:
# - split down, shift-x close tab, w and shift-n workspaces (no create action
# exists; the picker creates them), shift-k / shift-j previous / next workspace (alt-k / alt-j
# belong to OmniWM),
# tab / shift-tab next / previous pane, r pane mode, ? palette.
# Agent vs terminal: the key alone opens an agent, with shift a terminal:
# c / shift-c tab. Splits stay on v (right) and - (down); shift-v / _
# split with a terminal (the app picks the direction). Canvas tab moves to o.
# t toggles the floating terminal (terminal tabs are on shift-c).
# Format: gentle-shell-gpui docs/integrations.md "Keymap file".
# Also installed: settings.json (theme Blue Glitch, KodeMono Nerd Font Mono for
# interface / code / terminal, transparency and blur, blue panel border, vim
# keys, typing particles off) and the custom themes in gentle-shell/themes
# (Blue Glitch, Kali Blue, Night City Blue).
# Files are copied, not linked, so the app (Settings, Keyboard, theme editor)
# can still write to them; the repo copy wins on the next switch: copy app-side
# changes back into gentle-shell/ to keep them. "Reload keymap" applies keys.
{
  home.activation.installGentleShellKeymap = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    target="$HOME/Library/Application Support/gentle-shell-gpui"
    $DRY_RUN_CMD ${pkgs.coreutils}/bin/mkdir -p "$target/themes"
    $DRY_RUN_CMD ${pkgs.coreutils}/bin/install -m 644 ${./gentle-shell/keymap.json} "$target/keymap.json"
    $DRY_RUN_CMD ${pkgs.coreutils}/bin/install -m 644 ${./gentle-shell/settings.json} "$target/settings.json"
    for theme in ${./gentle-shell/themes}/*; do
      $DRY_RUN_CMD ${pkgs.coreutils}/bin/install -m 644 "$theme" "$target/themes/$(${pkgs.coreutils}/bin/basename "$theme")"
    done
  '';
}
