{ lib, pkgs, ... }:

let
  script = builtins.readFile ./scripts/omniwm/activate.sh;
  runScript = args: ''
    ${pkgs.bash}/bin/bash -s -- ${args} <<'OMNIWM_ACTIVATION'
${script}
OMNIWM_ACTIVATION
  '';
in
{
  # Reject unsupported hosts before Home Manager's write boundary.
  home.activation.checkOmniWM = lib.hm.dag.entryBefore [ "writeBoundary" ]
    (runScript "--check-platform");

  # Install OmniWM and retire legacy services without adding a launch agent.
  home.activation.setupOmniWM = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    if [ -z "''${DRY_RUN_CMD:-}" ]; then
      ${runScript ""}
    fi
  '';

  home.activation.installOmniWMConfig = lib.hm.dag.entryAfter [ "setupOmniWM" ] ''
    if [ -z "''${DRY_RUN_CMD:-}" ]; then
      (
        shopt -s dotglob nullglob
        copyOmniWMConfig() {
          local source="$1" destination="$2" item target mode
          if [ ! -d "$destination" ]; then
            ${pkgs.coreutils}/bin/install -d -m 0755 -- "$destination"
          fi
          for item in "$source"/*; do
            target="$destination/''${item##*/}"
            if [ -d "$item" ]; then
              copyOmniWMConfig "$item" "$target"
            else
              # Keep managed copies writable, with shell scripts also executable.
              mode=0644
              case "$target" in "$HOME/.config/omniwm/scripts/"*.sh) mode=0755 ;; esac
              ${pkgs.coreutils}/bin/install -m "$mode" -- "$item" "$target"
            fi
          done
        }
        copyOmniWMConfig "${./omniwm}" "$HOME/.config/omniwm"

        # Retire only the old copied widgets; unshadow the app-managed panels.
        for widget in battery-details battery-details-center clock clock-center \
          control-center control-center-center stats stats-center volume volume-center wifi wifi-center; do
          retired="$HOME/.config/omniwm/shell/gentleman/widgets/$widget"
          if [ -L "''${retired%/*}" ] || [ -L "$retired" ] || [ ! -d "$retired" ]; then continue; fi
          # Only the files this repo installed; anything the user added stays.
          ${pkgs.coreutils}/bin/rm -f -- "$retired/init.luau" "$retired/settings.luau"
          ${pkgs.coreutils}/bin/rmdir -- "$retired" 2>/dev/null || true
        done
      )

      # Trackpad: OmniWM owns horizontal swipes (4 fingers switch workspaces,
      # 3 fingers scroll Niri columns), so macOS full-screen/Space swipes are off.
      for domain in com.apple.AppleMultitouchTrackpad com.apple.driver.AppleBluetoothMultitouch.trackpad; do
        /usr/bin/defaults write "$domain" TrackpadThreeFingerHorizSwipeGesture -int 0
        /usr/bin/defaults write "$domain" TrackpadFourFingerHorizSwipeGesture -int 0
      done

      /usr/bin/defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 163 "<dict><key>enabled</key><true/><key>value</key><dict><key>parameters</key><array><integer>110</integer><integer>45</integer><integer>786432</integer></array><key>type</key><string>standard</string></dict></dict>"
      /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u 2>/dev/null || true
    fi
  '';
}
