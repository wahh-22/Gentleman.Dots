# Personal setup (this fork)

This fork of `nix-migration` carries a personal setup: Gentleman Blue everywhere,
OmniWM with a Night City cyberpunk bar, Gentle Shell Desktop and Rex with
Herdr-style keys, Kode Mono with Nerd Font glyphs, and the Neovim
personalizations (DBUI, Kali dashboard).

## Install on a Mac

1. Install Nix and Homebrew.
2. Clone this repo and set your macOS user in `flake.nix` (`username = "…"`).
3. Apply it:

   ```sh
   nix run github:nix-community/home-manager -- switch --flake .#gentleman -b backup
   ```

Home Manager installs and configures everything below on every switch.

## What the switch sets up

| Area | Where in the repo |
| --- | --- |
| Gentleman Blue theme: Neovim (transparent, spell undercurls), Fish/Starship/Atuin/fzf/ls, Herdr, Lazygit, Ghostty/Kitty/Alacritty/WezTerm | `nvim/`, `fish/`, `starship.nix`, `atuin/`, `herdr/`, `config/lazygit/`, terminal modules |
| Kali dragon logos: Neovim dashboard (two panes), OpenCode, Pi widget | `nvim/lua/plugins/ui.lua`, `opencode/`, `pi/` |
| Neovim personalizations: DBUI with project `.env` + SSH tunnels, `<leader>d` databases, `<leader>e` Oil… | `nvim/` |
| OmniWM: workspaces (1 Social on the Mac, 2 Dev / 3 / 4 on the external display), Night City bar with AI quota and shortcut cheat sheet, neon borders, gaps, gestures (4 fingers switch workspaces), Discord/WhatsApp pinned, Option+Shift+N moves and follows | `omniwm/`, `omniwm.nix` |
| macOS: Notification Center on Ctrl+Option+N, trackpad horizontal swipes handed to OmniWM | `omniwm.nix` |
| Fonts: KodeMono Nerd Font Mono (built), IosevkaTerm NF | `fonts/`, `flake.nix` |
| Gentle Shell Desktop: keymap (leader Ctrl+A), settings, themes Blue Glitch / Kali Blue / Night City Blue | `gentle-shell/`, `gentle-shell.nix` |
| Rex: Herdr-style keybindings | `rex/`, `rex.nix` |
| `gz`: open a frequent folder (zoxide) as a Gentle Shell workspace with an agent | `fish/functions/gz.fish` |

App-owned files (OmniWM `settings.luau`, Gentle Shell `settings.json`/keymap/themes,
Rex `init.lua`) are copied writable. Changes made inside those apps are
overwritten on the next switch unless you copy them back into the repo.

## Manual steps macOS does not allow to automate

Do these once per Mac, after the first switch:

1. **Apps**: install Gentle Shell Desktop and Rex (OmniWM is installed by the switch through Homebrew).
2. **OmniWM**: open it, enable **Start at Login** in its settings, and grant
   **Accessibility** when asked (System Settings › Privacy & Security › Accessibility).
3. **Accessibility for `/usr/bin/osascript`** (same pane, **+**, ⌘⇧G): needed by the
   bar clock (Notification Center) and by the Discord/WhatsApp pins.
4. **Discord and WhatsApp**: open both once; the pins place them automatically.
5. **Gentle Shell Desktop**: run **Reload keymap** from the palette (or restart it)
   the first time; pick nothing else, the settings and themes are already in place.
6. **Trackpad swipes**: log out and back in once so macOS picks up the disabled
   horizontal swipe gestures.
