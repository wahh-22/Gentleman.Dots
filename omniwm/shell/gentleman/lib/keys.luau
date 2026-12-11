-- OmniWM shortcut cheat sheet (Night City): a keyboard button in the bar and a
-- grouped popout. Keep GROUPS in sync with settings.luau and init.luau.
local night = require("./night")
local look = require("./look")

local M = {}

local GROUPS = {
    { title = "Workspaces", rows = {
        { "⌥ 1…4", "Go to workspace" },
        { "⌥ ⇧ 1…4", "Send window there and follow it" },
        { "⌃ ⌥ Tab", "Previous workspace" },
        { "4 fingers ← →", "Previous / next workspace" },
        { "⌃ ⌥ ⇧ ↑ ↓", "Send window to workspace up / down" },
    } },
    { title = "Focus", rows = {
        { "⌥ H J K L", "Focus left / down / up / right" },
        { "⌥ Tab", "Previous window" },
        { "⌥ Home / End", "First / last column" },
        { "⌃ ⌥ 1…9", "Go to column N" },
        { "⌃ ⌘ Tab", "Next monitor" },
    } },
    { title = "Move", rows = {
        { "⌥ ⇧ ← ↓ ↑ →", "Move window" },
        { "⌃ ⌥ ⇧ ← →", "Move column" },
        { "⌃ ⌥ Home / End", "Column to first / last" },
        { "⌥ T", "Stack column as tabs" },
        { "3 fingers ← →", "Scroll columns" },
    } },
    { title = "Size", rows = {
        { "⌥ . / ⌥ ,", "Next / previous column width" },
        { "⌥ − / ⌥ =", "Shrink / grow column" },
        { "⌥ ⇧ − / ⌥ ⇧ =", "Shrink / grow window in column" },
        { "⌥ ⇧ F", "Full-width column" },
        { "⌃ ⌥ F", "Expand into free space" },
        { "⌥ ⇧ B", "Balance sizes" },
        { "⌥ Return", "Fullscreen" },
    } },
    { title = "Tools", rows = {
        { "⌥ ⇧ O", "Overview" },
        { "⌃ ⌥ Space", "Command palette" },
        { "⌥ `", "Quake terminal" },
        { "⌥ ⇧ L", "Toggle Niri / Dwindle" },
        { "⌃ ⌥ M", "App menu at the pointer" },
        { "⌥ ⌘ Z / ⌥ ⇧ ⌘ Z", "Undo / redo layout" },
    } },
    { title = "Bar & system", rows = {
        { "⌃ ⌥ B", "Show / hide this bar" },
        { "⌃ ⌥ N", "Notification Center" },
        { "Hyper ,", "OmniWM settings" },
    } },
}

-- Bar button: a blue keyboard glyph that opens the cheat sheet.
function M.button(ctx)
    return ui.row{ pad = 4, radius = 2, hover = "accent/0.12", help = "OmniWM shortcuts",
        onClick = ui.popout,
        look.glyph{ name = "keyboard", w = 16, h = 16, color = "tertiaryAccent" } }
end

function M.popout(ctx)
    local width = 420
    local panel = { w = width + 28, look.heading("Shortcuts", width) }
    for _, group in GROUPS do
        local rows = { w = width, gap = 3,
            ui.text{ text = string.upper(group.title), color = "tertiaryAccent", font = night.FONT, size = 11, weight = "bold" } }
        for _, row in group.rows do
            rows[#rows + 1] = ui.row{ w = width - 24, gap = 10,
                ui.text{ text = row[1], color = "accent", font = night.FONT, size = 12, weight = "semibold",
                    reserve = "⌥ ⇧ ⌘ ← ↓ ↑ →" },
                look.text{ text = row[2], size = 12, grow = 1 } }
        end
        panel[#panel + 1] = look.group(rows)
    end
    return look.panel(ctx, panel)
end

return M
