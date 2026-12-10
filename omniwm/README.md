# Gentleman OmniWM profile

- `settings.luau` defines the workspaces, window rules, gaps, borders, and key bindings.
- `init.luau` exports `open-notification-center`, which uses `osascript` to press the **Ctrl+Option+N** shortcut set by Home Manager.
- `shell/shell.luau` assembles the Night City workspace bar. `shell/gentleman/` holds the `gentleman-blue` theme, its Luau helpers, and the widgets the bar uses. Left-click the clock to open Notification Center; right-click it for OmniWM's calendar.

## AI quota readout

The Mac bar shows quotas on the right; the Samsung bar shows them next to the centered workspaces. `CLA` (Claude) and `GPT` (OpenAI/Codex) show the 5-hour and 7-day windows; `OC` (OpenCode Go) shows the 5-hour and monthly windows. Each four-cell bar is followed by the integer percentage **used**. Bars are cyan by default; both the bar and number turn yellow at 70% and red at 90%.

OmniWM polls shortly after startup and every five minutes. Click the readout to request a refresh (the provider fetch cooldowns still apply). The scripts use the credentials already stored by the provider CLIs; they don't renew tokens. Snapshots live in `${XDG_CACHE_HOME:-$HOME/.cache}/omniwm`. Failed fetches keep the last successful snapshot, and providers with no data are hidden.

## Installation and local edits

Home Manager copies this tree into `~/.config/omniwm/` on every switch. The managed files stay writable, but local edits to them are overwritten at the next switch. Copy app changes back here first, for example from the repository root:

```sh
cp "$HOME/.config/omniwm/settings.luau" omniwm/settings.luau
```

For shell changes, copy the corresponding files from `~/.config/omniwm/shell/` back to `omniwm/shell/`. Leave the app-managed `shell/default/` out of the repo. Widget copies from OmniWM 0.9.0's default widgets are GPL-2.0 (see their SPDX headers) and do not receive upstream updates automatically.
