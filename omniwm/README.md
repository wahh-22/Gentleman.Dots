# Gentleman OmniWM profile

- `settings.luau` defines the workspaces, window rules, gaps, borders, and key bindings.
- `init.luau` exports `open-notification-center`, which uses `osascript` to press the **Ctrl+Option+N** shortcut set by Home Manager.
- `shell/shell.luau` assembles the Night City workspace bar. `shell/gentleman/` holds the `gentleman-blue` theme, its Luau helpers, and the widgets the bar uses. Left-click the clock to open Notification Center; right-click it for OmniWM's calendar.

## AI quota readout

The Mac bar shows quotas next to the workspaces on the left; the Samsung bar shows them next to the centered workspaces. Each provider shows its logo (16pt, blue) and a tag per window (`5H`, `WK`; the monthly window appears only in the detail popout). Claude and OpenAI/Codex show the 5-hour and 7-day windows; `OC` (OpenCode Go) shows the 5-hour, 7-day and monthly windows. The four cells and the integer next to them show the percentage **remaining** (`100 − used`). Bars are cyan by default; both the bar and number turn yellow at 30% remaining or less and red at 10% or less.

Left-click the readout to open **AI Quota**. Each provider highlights its lowest remaining percentage, with remaining and used percentages, time until reset (when known), and the age of the last snapshot. Right-click the bar or choose **Refresh** in the popout to request a refresh; provider fetch cooldowns still apply.

OmniWM polls shortly after startup and every five minutes. The scripts use the credentials already stored by the provider CLIs; they don't renew tokens. Snapshots live in `${XDG_CACHE_HOME:-$HOME/.cache}/omniwm`. Failed fetches keep the last successful snapshot, and providers with no data are hidden.

## Installation and local edits

Home Manager copies this tree into `~/.config/omniwm/` on every switch. The managed files stay writable, but local edits to them are overwritten at the next switch. Copy app changes back here first, for example from the repository root:

```sh
cp "$HOME/.config/omniwm/settings.luau" omniwm/settings.luau
```

For shell changes, copy the corresponding files from `~/.config/omniwm/shell/` back to `omniwm/shell/`. Leave the app-managed `shell/default/` out of the repo. Widget copies from OmniWM 0.9.0's default widgets are GPL-2.0 (see their SPDX headers) and do not receive upstream updates automatically.
