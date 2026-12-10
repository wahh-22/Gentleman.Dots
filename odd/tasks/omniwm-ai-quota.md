# OmniWM AI quota readout

Show AI provider usage limits in the OmniWM Night City bar, as SketchyBar did, shipped from the dots (`omniwm/`, installed by `omniwm.nix`).
Reference implementation: branch `wahh-omniwm`, checkout `/tmp/gdots-wahh-omniwm/sketchybar/plugins/ai_quota_fetch.sh` (+ `ai_quota.sh`, `sketchybar/tests/ai_quota_test.sh`).

## Specs

- S1: User request: "ahora vamos a ver si es posible poner los limites de uso de los proveedores de ia que teniamos en sketchybar".
- S2: Format chosen by the user: "Con mini barras de carga" — preview: `CLA ▮▮▯▯ 12  ▮▮▮▯ 40   GPT ▮▯▯▯ 8 …` (percentage + small cyan bar per provider and window).
- S3: Providers chosen by the user: Claude (5h and 7-day windows), OpenAI / Codex (5h and 7-day), OpenCode Go (5h and monthly).
- S4: Data: reuse the reference fetch logic unchanged in behavior — one HTTPS GET per provider usage endpoint with the credential its own CLI stores locally, no retries, no token renewal; a failed read keeps the previous snapshot. Thresholds: warning (yellow) at >= 70%, error (red) at >= 90%.
- S5: Plumbing: `omniwm/init.luau` runs the fetch on an OmniWM timer and publishes values to the bar with `omniwm.dispatch("shell", "set", key, value)` (read by widgets as `ctx.data.vars[key]`). No extra launchd service.
- S6: Bar placement follows the existing layout: Mac bar in the right lane, Samsung inside the centered group (same isMainBar split as the other widgets). Night City style (Kode Mono, blue labels, cyan bars).
- S7: Everything ships in `omniwm/` and is installed by Home Manager; tests cover the parsing/summary and the activation install.

- S8: User request: "y puedes crear como un widget para ver todos los detalles completos, pero como asi: [battery popout screenshot] y colocalo que salga lo restante, no lo usado". Clicking the quota readout opens a popout styled like OmniWM's battery-details popout (title, highlighted card, details section) with full details per provider and window: remaining %, used %, and time until reset.
- S9: Show remaining (100 - used) instead of used, in the bar and the popout. Thresholds flip: warning (yellow) when remaining <= 30%, error (red) when remaining <= 10%. Bar cells show remaining.

- S10: User request: "le puedes poner a cada proveedor el icono del proveedor, pero obviamente en color azul. y que en el detalle salga la fecha y hora que se renueva cada limite". Provider logos in blue (tertiaryAccent) in the bar and the popout; the popout shows the renewal date and time of every window.

## Tasks

- T1 (S1-S7) Port the fetch script into `omniwm/scripts/`, add a summary step, the init.luau timer + vars, the `night-ai` / `night-ai-center` widgets, shell.luau placement, install + tests. Route: worker. Commit: f3a5f67. Evidence: fetch script identical to reference except name/cache dir; test_omniwm.py 17 OK (RED: 3 failures before), verifier 2 OK; bash -n ok; nix build activationPackage rc=0.
- T3 (S8-S9) Popout with full details + remaining instead of used; publish reset times. Route: worker. Commit: bb89ddd. Evidence: test_omniwm.py all OK, verifier 2 OK, bash -n ok, nix build rc=0.
- T4 (S10) Blue provider logos (Simple Icons paths via ui.path) + renewal date/time in the popout. Route: inline. Commit: see git log (feat(omniwm): provider logos). Evidence: live load without errors; test_omniwm.py OK.
- T2 (S5-S7) Home Manager switch and verify the bar shows the three providers. Route: inline. Commit: n/a. Evidence: switch rc=0; scripts installed in ~/.config/omniwm/scripts; first timer run fetched claude/openai/opencode-go status ok; summary: claude 5h 19 / 7d 7, openai 7d 1 (no 5h window returned), opencode-go 5h 0 / monthly 61; night-ai and night-ai-center loaded without errors. Visual check pending from the user (screen captures do not include the bar).

## Log

- L1: "ahora vamos a ver si es posible poner los limites de uso de los proveedores de ia que teniamos en sketchybar"
- L5: "le puedes poner a cada proveedor el icono del proveedor, pero obviamente en color azul. y que en el detalle salga la fecha y hora que se renueva cada limite"
- L4: T3 switch evidence: switch rc=0; ai-quota.sh prints reset epochs and fetched_at for claude/openai/opencode-go; night-ai and night-ai-center reloaded without errors. Popout visual check pending from the user.
- L3: "y puedes crear como un widget para ver todos los detalles completos, pero como asi: [battery popout] y colocalo que salga lo restante, no lo usado"
- L2: Format answer: "Con mini barras de carga". Providers answer: Claude, OpenAI / Codex, OpenCode Go.
