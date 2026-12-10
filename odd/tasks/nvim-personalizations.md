# Neovim personalizations from the fork

Bring the fork's own Neovim customizations (including vim-dadbod-ui / DBUI) from branch `wahh-omniwm` onto `upstream-preview`, on top of upstream's current config.
Reference checkout: `/tmp/gdots-wahh-omniwm`. Fork point: `git merge-base wahh-omniwm upstream/nix-migration`.

## Specs

- S1: User request: "si, ahora viendo nvim en gentle shell, colocale tambien las personalizaciones que habiamos hecho antes, incluido lo de dbui".
- S2: Port only the fork's own changes: for each file, `git diff <fork-point> wahh-omniwm -- <file>`. Do not revert upstream changes made after the fork point.
- S3: Already ported, keep as they are now: Gentleman Blue colorscheme selection, lualine `theme = "auto"`, the Kali dashboard header and the two-pane dashboard layout (`nvim/lua/plugins/ui.lua`, `colorscheme.lua`, `nvim-oil-minimal`). Do not swap the Kanagawa plugin fork the reference used in `colorscheme.lua`.
- S4: Include the DBUI setup `nvim/lua/plugins/dadbod.lua` (verified: it reads credentials from each project's `.env`, nothing hard-coded) with its SSH tunnel health check.
- S5: Include the other fork changes: keymaps, lazy.lua, avante, blink, code-companion, comment, copilot-chat, copilot, disabled, nvim-dap, obsidian (disabled + workspace name, which also removes upstream's snacks.picker startup error), oil, the trimmed overrides.lua (the fork kept the file), which-key, and the dashboard's Git Status section / Projects change in ui.lua.
- S6: Full Neovim startup must not report errors after the change.

## Tasks

- T1 (S1-S6) Replay the fork's nvim changes file by file and verify. Route: worker. Commit: 761fc39. Evidence: 16 files; 15 non-UI files match the fork blobs; ui.lua keeps S3 items; luac -p 16 PASS; each plugin spec loads headless.
- T2 (S6) Home Manager switch and verify a full headless Neovim startup without errors. Route: inline. Commit: n/a. Evidence: switch rc=0; dadbod.lua installed; full headless startup in a temp cwd: colors=gentleman-blue, :DBUI exists, 0 error messages (the upstream snacks.picker/obsidian error is gone). Live DB connections / SSH tunnels not tested.

## Log

- L1: "si, ahora viendo nvim en gentle shell, colocale tambien las personalizaciones que habiamos hecho antes, incluido lo de dbui"
