# Gentleman Blue everywhere (batch 1)

Make `gentleman-blue` (Night City palette) the default theme across the daily-use tools on branch `upstream-preview`.
Port existing Blue assets from branch `wahh-omniwm` (checkout at `/tmp/gdots-wahh-omniwm`) and derive Blue where none exists.

## Specs

- S1: User request: "ok, ahora personaliza esa rama para que en todas partes se use nuestro tema blue". "esa rama" = `upstream-preview`; "nuestro tema blue" = `gentleman-blue` from `wahh-omniwm`.
- S2: Scope chosen by the user for this batch: "Lo que usas a diario": Neovim (+lualine and Oil), Fish+Starship+Atuin (+fzf/ls), Herdr, Lazygit, and the terminals Ghostty, Kitty, Alacritty and WezTerm. Deferred to a later batch: Zellij, Tmux, Zed, Television, bat, Nushell, Zsh, OpenCode.
- S3: Saved preferences, chosen by the user: "Pasar a blue también lo guardado". After the switch, run the selectors (`fish-theme gentleman-blue`, `herdr-theme gentleman-blue`) so this Mac is Blue immediately. Shipped code keeps respecting an existing saved choice; only the default changes.
- S4: Canonical palette (Night City), source `wahh-omniwm` `nvim/colors/gentleman-blue.lua:2-15,224-230` and `herdr/profiles/gentleman-blue.toml:7-29`: bg `#05070F`, surface `#070B1A`, active row `#10182E`, selection/border `#1C2C54`, fg `#DBE9FF`, muted `#4A5578`; blue `#347AFF`, cyan `#5CE1FF`, violet `#7C5CFF`, green `#4DFF88`, yellow `#FFD23D`, orange `#FF9F1C`, red `#FF6B7A`. Terminal ANSI 16 colors follow the order defined in `nvim/colors/gentleman-blue.lua` (terminal_color_0..15).
- S5: Keep the existing profiles (`gentleman`, `gentleman-cute`) working and selectable; Blue is added, not a replacement. Keep `upstream-preview`'s other behavior unchanged, in particular Herdr does not auto-start from Fish.

- S6: User request: "el logo de kali linux tambien debe remplazar todo logo". Use the Kali dragon braille art from `wahh-omniwm` wherever a startup logo is shown: Neovim dashboard header, OpenCode TUI logo, Pi startup widget.

## Tasks

- T1 (S1,S2,S4,S5) Neovim: add `nvim/colors/gentleman-blue.lua`, select it in LazyVim and lualine, share it with the Oil minimal Neovim. Route: worker. Commit: b3ea924. Evidence: palette byte-identical to reference; headless nvim loads gentleman-blue (StatusLine #DBE9FF/#1C2C54), lualine theme=auto, simulated Oil init loads gentleman-blue; luac -p and nix parse clean.
- T2 (S1,S2,S4,S5) Fish + Starship + Atuin + fzf + ls: Blue profile, selector, default Blue, with tests. Route: worker. Commit: 0d3a1b6. Evidence: fish-theme-atuin.sh RED (startup Cute #F6EFF3 instead of Blue #DBE9FF) then GREEN; fish-theme-ls.sh RED (no gentleman-blue.fish) then GREEN; both rerun by parent pass; nix parse clean.
- T3 (S1,S2,S4,S5) Herdr: Blue profile + `herdr-theme` script, default Blue for new configs, existing config preserved, with tests. Route: worker. Commit: 7738ca4. Evidence: herdr/tests/theme-profiles.sh RED (Blue profile missing) then GREEN; rerun by parent passes; nix parse and bash -n clean.
- T4 (S1,S2,S4) Lazygit: ship the Blue `config.yml` through Home Manager. Route: inline. Commit: b59916f. Evidence: flake parses; `nix eval` resolves the home.file source; YAML loads.
- T5 (S1,S2,S4,S5) Terminals Ghostty, Kitty, Alacritty, WezTerm: Blue palette as the active colors. Route: worker. Commit: e6529d2. Evidence: ghostty +validate-config ok; kitty/wezterm nix parse ok; alacritty TOML loads; WezTerm Lua passes luac (upstream's failed: stdin:47 unexpected '}'); 16 ANSI slots match the reference order. WezTerm runtime load not checked (CLI unavailable).
- T7 (S6) Neovim dashboard: replace the Snacks header in `nvim/lua/plugins/ui.lua` with the Kali art from `wahh-omniwm`. Route: inline. Commit: 290deb3. Evidence: luac ok; header starts with the Kali braille art; installed ~/.config/nvim ui.lua contains it.
- T8 (S6) OpenCode: port the `gentle-logo` TUI plugin (`opencode.nix`, `opencode/install-logo.sh`, `opencode/tui-plugins/gentle-logo/tui.tsx`, `opencode/tui.json`). Route: inline. Commit: 06abc3b. Evidence: install-logo.sh in an isolated XDG_CONFIG_HOME registers the plugin, is idempotent, preserves existing keys; after switch cli.json plugins include ./tui-plugins/gentle-logo alongside the existing ones. `opencode/tui.json` not ported: unmanaged by Nix and unrelated (quota plugin).
- T9 (S6) Pi: port `pi-kali.nix` and `pi/` (widget, installer, tests), import it in `flake.nix`, extend the OmniWM import-list test. Route: inline. Commit: 5d9bdc3. Evidence: bun test pi/tests 118 pass 0 fail; OmniWM tests 14 OK; after switch the widget is deployed to ~/.pi/agent and ~/.gentle-shell/agent; installed file = ownership header line + the repo file, otherwise identical.
- T6 (S3) Apply: Home Manager switch, run the selectors, verify. Route: inline. Commit: n/a. Evidence: switch rc=0, Blue assets linked; `fish-theme gentleman-blue` and `herdr-theme gentleman-blue` ok (Herdr reload diagnostics []); fresh Fish: theme=gentleman-blue, STARSHIP_CONFIG=gentleman-blue.toml, LS_COLORS/LSCOLORS/fzf Blue; Atuin theme.name=gentleman-blue; full nvim config colors=gentleman-blue; ghostty +validate-config ok; kitty background #05070F.

## Log

- L1: "ok, ahora personaliza esa rama para que en todas partes se use nuestro tema blue"
- L2: Scope answer: "Lo que usas a diario (recomendado)". Saved preferences answer: "Pasar a blue también lo guardado".
- L3: Exploration map (gentle-ai-explore, task mxhpvdo0-1-83j6) gave per-tool evidence; palette in S4.
- L5: "el logo de kali linux tambien debe remplazar todo logo"
- L4: Pre-existing, out of scope: full nvim startup reports `Failed to run config for obsidian.nvim ... pickers/init.lua:33: not implemented for snacks.picker` (upstream `nvim/lua/plugins/obsidian.lua:26`). wahh-omniwm had Obsidian disabled. Candidate for a later customization.
