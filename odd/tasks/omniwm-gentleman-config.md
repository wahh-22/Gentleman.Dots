# OmniWM Gentleman config in the dots

Version the hand-built OmniWM setup (Night City cyberpunk bar, theme, workspaces, borders, gaps, shortcuts) in `upstream-preview` and install it with Home Manager.
Source of truth today: `~/.config/omniwm/` on this Mac (built interactively, not in the repo).

## Specs

- S1: User request: "bueno, realiza eso. pero que quede desde los dots". "eso" = left click on the bar clock opens OmniWM's calendar again, and macOS "Show Notification Center" is bound to ctrl+option+N.
- S2: Scope chosen by the user: "Todo, incluido settings.luau". The repo carries `settings.luau` too (workspaces 1 Social/main, 2 Dev + 3 + 4 secondary; Rex `layout = "tile"` rule; neon blue border with gradient + glow; `gaps.size = 6`; ctrl+option+B toggles the workspace bar; `windowLevel = "popup"`), plus the shell profile: `shell/shell.luau` and `shell/gentleman/` (theme `gentleman-blue`, widgets, `lib/night.luau`, `lib/look.luau`, `fonts/KodeMono[wght].ttf`).
- S3: Consequence accepted by the user: Home Manager reinstalls these files on every switch, so changes made in the OmniWM app must be copied back to the repo or they are lost.
- S4: Files are copied (writable), not symlinked into the Nix store, because OmniWM writes `settings.luau`.
- S5: Keep upstream's OmniWM activation behavior (install the app if missing, disable yabai/skhd/sketchybar) and its tests passing.

## Tasks

- T1 (S1) Live revert: clock left click opens OmniWM's calendar; remove the failing `open-notification-center` init.luau command; bind ctrl+option+N (symbolic hotkey 163). Route: inline. Commit: n/a (live config). Evidence: clock widgets have no invokeFlexCommand; `~/.config/omniwm/init.luau` moved to /tmp backup; hotkey 163 = (110, 45, 786432) enabled.
- T2 (S1-S5) Import `~/.config/omniwm` into `omniwm/` in the repo and install it from `omniwm.nix` (copy on activation) together with the hotkey 163 defaults; update docs and tests. Route: worker. Commit: cfc54a1. Evidence: 32 files byte-identical to ~/.config/omniwm (font copied by parent); test_omniwm.py 15 OK (RED: installOmniWMConfig absent, then init.luau absent), verifier regressions 2 OK; nix build activationPackage rc=0.
- T3 (S2-S4) Home Manager switch and verify the installed files match the repo and OmniWM loads them without errors. Route: inline. Commit: n/a. Evidence: switch rc=0, installOmniWMConfig ran; 32 installed files identical to repo; settings.luau writable; shell/default kept; hotkey 163 = (110,45,786432) enabled; no OmniWM Rejected/error lines. Pending: user confirmation that the clock click opens Notification Center.

## Log

- L1: "bueno, realiza eso. pero que quede desde los dots"
- L2: Scope answer: "Todo, incluido settings.luau".
- L4: User correction: "ok, pero que al dar click en el reloj abra el centro de notificacion, como dijiste que lo haria". Clock left click now presses ctrl+option+N via init.luau `open-notification-center` (osascript key code 45); right click keeps OmniWM's calendar.
- L3: Opening Notification Center from the clock was dropped: AppleScript via System Events fails with "Can't get menu bar 1 of process ControlCenter" even with osascript in Accessibility, and `open -b com.apple.notificationcenterui` shows nothing.
