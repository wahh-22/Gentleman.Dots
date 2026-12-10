# Gentleman OmniWM profile

- `settings.luau` defines the workspaces, window rules, gaps, borders, and key bindings.
- `init.luau` exports `open-notification-center`, which uses `osascript` to press the **Ctrl+Option+N** shortcut set by Home Manager.
- `shell/shell.luau` assembles the Night City workspace bar. `shell/gentleman/` holds the `gentleman-blue` theme, its Luau helpers, and the widgets the bar uses. Left-click the clock to open Notification Center; right-click it for OmniWM's calendar.

Home Manager copies this tree into `~/.config/omniwm/` on every switch. The managed files stay writable, but local edits to them are overwritten at the next switch. Copy app changes back here first, for example from the repository root:

```sh
cp "$HOME/.config/omniwm/settings.luau" omniwm/settings.luau
```

For shell changes, copy the corresponding files from `~/.config/omniwm/shell/` back to `omniwm/shell/`. Leave the app-managed `shell/default/` out of the repo. Widget copies from OmniWM 0.9.0's default widgets are GPL-2.0 (see their SPDX headers) and do not receive upstream updates automatically.
