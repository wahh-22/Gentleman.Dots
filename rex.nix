{ lib, pkgs, ... }:

# Rex terminal: Herdr-style keybindings (rex/init.lua). Prefix ctrl+a, then the
# key: c new tab, n / p tabs, v / - split, h j k l focus, x close, z zoom,
# r resize mode, w workspace picker. Copied (not linked) so Rex can rewrite it;
# the repo copy wins on the next switch. `rex config reload` applies changes.
{
  home.activation.installRexConfig = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    $DRY_RUN_CMD ${pkgs.coreutils}/bin/mkdir -p "$HOME/.config/rex"
    $DRY_RUN_CMD ${pkgs.coreutils}/bin/install -m 644 ${./rex/init.lua} "$HOME/.config/rex/init.lua"
  '';
}
