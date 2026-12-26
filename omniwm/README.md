# Gentleman OmniWM profile

- `settings.luau` defines the workspaces, window rules, gaps, borders, and key bindings.
- `init.luau` exports `open-notification-center`, which uses `osascript` to press the **Ctrl+Option+N** shortcut set by Home Manager.
- `shell/shell.luau` assembles the Night City workspace bar. The profile draws its own system status buttons; their panels come directly from OmniWM and update with the app. Left-click the clock to open Notification Center; right-click it for OmniWM's calendar. A static icon with an “unavailable” tooltip means the widget could not render. System panel shortcuts still work if the panel is available. Each affected widget logs its first error; see `/usr/bin/log show --last 10m --info --predicate 'process == "OmniWM"'`.

## AI quota readout

The Mac bar shows quotas next to the workspaces on the left; the Samsung bar shows them next to the centered workspaces. Each provider shows its logo (16pt, blue) and a tag per window (`5H`, `WK`; the monthly window appears only in the detail popout). Claude and OpenAI/Codex show the 5-hour and 7-day windows; `OC` (OpenCode Go) shows the 5-hour, 7-day and monthly windows. The four cells and the integer next to them show the percentage **used**. Bars are cyan by default; both the bar and number turn yellow from 70% used and red from 90% used.

Left-click the readout to open **AI Quota**. Each provider highlights its highest used percentage, with used and remaining percentages, time until reset (when known), and the age of the last snapshot. Right-click the bar or choose **Refresh** in the popout to request a refresh; provider fetch cooldowns still apply.

OmniWM polls shortly after startup and every five minutes. The scripts use credentials already stored by the provider CLIs and never renew tokens themselves. If Claude's access token is expired or the usage endpoint returns HTTP 401, OmniWM runs `claude auth status --json` once to give Claude Code a chance to renew its own credentials. If that leaves the token expired (or unchanged after a 401), it makes one tiny Haiku request (`claude -p` without tools, MCP servers or a saved session), because a real request gives Claude Code another chance to renew and save its token (it can still fail); Claude Code 2.1.346 `auth status` does not always renew. These commands are bounded to about 20 and 30 seconds, including cleanup of Claude Code and children in its process group; detached children are outside that bound. OmniWM then re-reads the credentials and attempts the usage request only if the token is still usable at that time. Snapshots live in `${XDG_CACHE_HOME:-$HOME/.cache}/omniwm`. Failed fetches keep the last successful snapshot, and providers with no data are hidden.

A snapshot older than 15 minutes (or without a fetch time) is **stale**: its meters turn grey and a yellow tag says why, using the last fetch result:

| Tag | Meaning | What to do |
|-----|---------|------------|
| `!AUTH` | Sign-in expired or rejected | Open the provider CLI (`claude`, `codex`, or `opencode auth login`), then Refresh |
| `!LOGIN` | No saved sign-in found | Sign in with the provider CLI, then Refresh |
| `!DENIED` | Access denied (403) | Check the account's plan |
| `!LIMIT` | Rate limited (429) | Nothing; retries in 15 minutes |
| `!NET` | Provider unreachable | Check the connection; retries every 5 minutes |
| `!SERVICE` | Provider service error | Nothing; retries every 5 minutes |
| `!FORMAT` | Unexpected usage reply | Update `scripts/ai-quota-fetch.sh` |
| `!OLD` | No recent fetch, no failure recorded | Press Refresh; if it stays, check OmniWM's log |

The popout repeats the reason and the fix at the top of that provider's card.

## Installation and local edits

Home Manager copies this tree into `~/.config/omniwm/` on every switch. The managed files stay writable, but local edits to them are overwritten at the next switch. Copy app changes back here first, for example from the repository root:

```sh
cp "$HOME/.config/omniwm/settings.luau" omniwm/settings.luau
```

For shell changes, copy the corresponding files from `~/.config/omniwm/shell/` back to `omniwm/shell/`. Leave the app-managed `shell/default/` out of the repo. Home Manager removes the retired system widget copies from the Gentleman profile so they no longer shadow OmniWM's panels.
