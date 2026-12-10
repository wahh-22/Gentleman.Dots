# Gentleman Blue everywhere (batch 1)

Make `gentleman-blue` (Night City palette) the default theme across the daily-use tools on branch `upstream-preview`.
Port existing Blue assets from branch `wahh-omniwm` (checkout at `/tmp/gdots-wahh-omniwm`) and derive Blue where none exists.

## Specs

- S1: User request: "ok, ahora personaliza esa rama para que en todas partes se use nuestro tema blue". "esa rama" = `upstream-preview`; "nuestro tema blue" = `gentleman-blue` from `wahh-omniwm`.
- S2: Scope chosen by the user for this batch: "Lo que usas a diario": Neovim (+lualine and Oil), Fish+Starship+Atuin (+fzf/ls), Herdr, Lazygit, and the terminals Ghostty, Kitty, Alacritty and WezTerm. Deferred to a later batch: Zellij, Tmux, Zed, Television, bat, Nushell, Zsh, OpenCode.
- S3: Saved preferences, chosen by the user: "Pasar a blue también lo guardado". After the switch, run the selectors (`fish-theme gentleman-blue`, `herdr-theme gentleman-blue`) so this Mac is Blue immediately. Shipped code keeps respecting an existing saved choice; only the default changes.
- S4: Canonical palette (Night City), source `wahh-omniwm` `nvim/colors/gentleman-blue.lua:2-15,224-230` and `herdr/profiles/gentleman-blue.toml:7-29`: bg `#05070F`, surface `#070B1A`, active row `#10182E`, selection/border `#1C2C54`, fg `#DBE9FF`, muted `#4A5578`; blue `#347AFF`, cyan `#5CE1FF`, violet `#7C5CFF`, green `#4DFF88`, yellow `#FFD23D`, orange `#FF9F1C`, red `#FF6B7A`. Terminal ANSI 16 colors follow the order defined in `nvim/colors/gentleman-blue.lua` (terminal_color_0..15).
- S5: Keep the existing profiles (`gentleman`, `gentleman-cute`) working and selectable; Blue is added, not a replacement. Keep `upstream-preview`'s other behavior unchanged, in particular Herdr does not auto-start from Fish.

## Tasks

- T1 (S1,S2,S4,S5) Neovim: add `nvim/colors/gentleman-blue.lua`, select it in LazyVim and lualine, share it with the Oil minimal Neovim. Route: worker. Commit: pending.
- T2 (S1,S2,S4,S5) Fish + Starship + Atuin + fzf + ls: Blue profile, selector, default Blue, with tests. Route: worker. Commit: pending.
- T3 (S1,S2,S4,S5) Herdr: Blue profile + `herdr-theme` script, default Blue for new configs, existing config preserved, with tests. Route: worker. Commit: pending.
- T4 (S1,S2,S4) Lazygit: ship the Blue `config.yml` through Home Manager. Route: inline. Commit: pending.
- T5 (S1,S2,S4,S5) Terminals Ghostty, Kitty, Alacritty, WezTerm: Blue palette as the active colors. Route: worker. Commit: pending.
- T6 (S3) Apply: Home Manager switch, run the selectors, verify. Route: inline. Commit: n/a.

## Log

- L1: "ok, ahora personaliza esa rama para que en todas partes se use nuestro tema blue"
- L2: Scope answer: "Lo que usas a diario (recomendado)". Saved preferences answer: "Pasar a blue también lo guardado".
- L3: Exploration map (gentle-ai-explore, task mxhpvdo0-1-83j6) gave per-tool evidence; palette in S4.
