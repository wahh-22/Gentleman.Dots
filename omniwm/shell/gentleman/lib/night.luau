-- Night City (cyberpunk) shared pieces for the gentleman profile widgets.
-- Palette roles come from themes/gentleman-blue.luau:
--   accent = cyan #5CE1FF, tertiaryAccent = blue #347AFF, foreground = #DBE9FF.

local look = require("./look")
local M = {}

M.FONT = "Kode Mono"
M.LABELS = { ["1"] = "SOCIAL", ["2"] = "DEV" }

function M.text(text: string, color: string, size: number?, weight: string?)
    return ui.text{ text = text, color = color, font = M.FONT, size = size or 13, weight = weight or "semibold" }
end

-- Workspace 1 lives on the built-in display, so its presence identifies the Mac bar.
function M.isMainBar(ctx): boolean
    for _, bws in (ctx.data.bar and ctx.data.bar.workspaces) or {} do
        if tostring(bws.id) == "1" then
            return true
        end
    end
    return false
end

local function globalState(ctx)
    local byId = {}
    for _, ws in ctx.data.workspaces or {} do
        -- ws.id is the short name ("1".."4"); ws.name is the displayName.
        byId[tostring(ws.id)] = ws
    end
    return byId
end

-- HUD corner brackets around a chip: four small L shapes.
local function corners(color: string)
    local s = 6
    local function corner(align: string, d: string)
        return ui.path{ w = s, h = s, align = align, viewBox = { 0, 0, 6, 6 }, d = d, fill = color }
    end
    return {
        corner("topLeading", "M0 0 H6 V1.5 H1.5 V6 H0 Z"),
        corner("topTrailing", "M0 0 H6 V6 H4.5 V1.5 H0 Z"),
        corner("bottomLeading", "M0 0 H1.5 V4.5 H6 V6 H0 Z"),
        corner("bottomTrailing", "M4.5 0 H6 V6 H0 V4.5 H4.5 Z"),
    }
end

-- App icons of a workspace (one per app). Click focuses that window.
-- ghost=true draws an empty box of the same width (for the glitch echo).
local function icons(windows, ghost: boolean)
    local row = { gap = 3, align = "center" }
    for _, item in windows or {} do
        if ghost then
            row[#row + 1] = ui.box{ w = 16, h = 16 }
        else
            row[#row + 1] = ui.stack{ w = 16, h = 16, onClick = "window focus " .. item.id,
                target = "window " .. item.id,
                ui.icon{ window = item.id, placeholder = "app.dashed", w = 15, h = 15,
                    opacity = if item.focused then 1 else 0.7 } }
        end
    end
    return if #row > 0 then ui.row(row) else nil
end

local function body(id: string, labelColor: string, codeColor: string, weight: string, windows, ghost: boolean?)
    local label = M.LABELS[id]
    local code = string.format("%02d", tonumber(id) or 0)
    local items = { gap = 6, align = "center", pad = 6, ui.box{ w = 2, h = 1 } }
    if label then
        -- Named workspace: small index code + name.
        items[#items + 1] = M.text(code, codeColor, 10, "bold")
        items[#items + 1] = M.text(label, labelColor, 13, weight)
    else
        -- Unnamed workspace: the number acts as its name.
        items[#items + 1] = M.text(code, labelColor, 13, weight)
    end
    local apps = icons(windows, ghost == true)
    if apps then
        items[#items + 1] = apps
    end
    items[#items + 1] = ui.box{ w = 2, h = 1 }
    return ui.row(items)
end

-- Focused workspace: angled HUD frame, cyan glow, blue glitch echo, underline.
local function focusedChip(id: string, windows)
    local echo = { dx = 2, dy = 2 }
    for _, c in corners("tertiaryAccent/0.45") do
        echo[#echo + 1] = c
    end
    echo[#echo + 1] = body(id, "tertiaryAccent/0", "tertiaryAccent/0", "bold", windows, true)
    local frame = { fill = "accent/0.06", shadow = "accent/0.35", shadowRadius = 4, shadowOffset = { x = 0, y = 0 } }
    for _, c in corners("accent") do
        frame[#frame + 1] = c
    end
    frame[#frame + 1] = body(id, "accent", "accent/0.75", "bold", windows)
    local underline = ui.path{ h = 2, align = "bottom", viewBox = { 0, 0, 100, 2 },
        d = "M12 0 H88 V2 H12 Z", fill = "accent" }
    return ui.stack{ ui.stack(echo), ui.stack(frame), underline }
end

-- Shown on this monitor but not focused: cyan label with a thin underline.
local function visibleChip(id: string, windows)
    local underline = ui.path{ h = 1, align = "bottom", viewBox = { 0, 0, 100, 1 },
        d = "M12 0 H88 V1 H12 Z", fill = "accent/0.7" }
    return ui.stack{ body(id, "accent", "accent/0.6", "bold", windows), underline }
end

local function idleChip(id: string, occupied: boolean, windows)
    local color = if occupied then "foreground" else "mutedForeground"
    return body(id, color, "tertiaryAccent/0.8", "semibold", windows)
end

-- Row of this monitor's workspaces with slanted separators.
function M.workspaces(ctx)
    local live = globalState(ctx)
    -- HUD start marker.
    local row = { gap = 6, align = "center", M.text("◢", "accent", 12, "bold") }
    for index, bws in (ctx.data.bar and ctx.data.bar.workspaces) or {} do
        local id = tostring(bws.id)
        local ws = live[id]
        local chip = if ws and ws.focused then focusedChip(id, bws.windows)
            elseif bws.focused then visibleChip(id, bws.windows)
            else idleChip(id, ws ~= nil and ws.windows > 0, bws.windows)
        chip.onClick = "switch-workspace " .. id
        chip.hover = "accent/0.10"
        chip.radius = 2
        if index > 1 then
            row[#row + 1] = M.sep()
        end
        row[#row + 1] = chip
    end
    return ui.row(row)
end

-- Blue // separator, used between workspaces and between bar groups.
function M.sep()
    return M.text("//", "tertiaryAccent", 13, "bold")
end

local function reading(label: string, value: string, hot: boolean)
    return ui.row{ gap = 4, align = "center",
        M.text(label, "tertiaryAccent", 10, "bold"),
        M.text(value, if hot then "warning" else "foreground", 13, "semibold") }
end

-- CPU, memory, volume and battery readout. Values >= 80% CPU/MEM or <= 20%
-- battery (not charging) turn warning yellow.
function M.status(ctx)
    local d = ctx.data
    local row = { gap = 12, align = "center" }
    if d.cpu ~= nil then
        local v = math.round(d.cpu)
        row[#row + 1] = reading("CPU", string.format("%d%%", v), v >= 80)
    end
    if d.memory ~= nil then
        local v = math.round(d.memory)
        row[#row + 1] = reading("MEM", string.format("%d%%", v), v >= 80)
    end
    if d.volume ~= nil then
        local v = math.round(d.volume)
        row[#row + 1] = reading("VOL", if d.muted then "MUTE" else string.format("%d%%", v), false)
    end
    if d.battery ~= nil then
        local v = math.round(d.battery)
        local text = string.format("%d%%", v) .. (if d.charging then "+" else "")
        row[#row + 1] = reading("BAT", text, v <= 20 and not d.charging)
    end
    return ui.row(row)
end

local AI_PROVIDERS = {
    { id = "claude", label = "CLA", name = "Claude", windows = { "five_hour", "seven_day" } },
    { id = "openai", label = "GPT", name = "OpenAI Codex", windows = { "five_hour", "seven_day" } },
    { id = "opencode-go", label = "OC", name = "OpenCode Go", windows = { "five_hour", "monthly" } },
}

local AI_WINDOW_LABELS = { five_hour = "5h", seven_day = "Week", monthly = "Month" }

local function quotaRemaining(used: number): number
    return math.clamp(100 - used, 0, 100)
end

local function quotaTint(remaining: number): string?
    return if remaining <= 10 then "error" elseif remaining <= 30 then "warning" else nil
end

local function refreshAIQuota()
    omniwm.invokeFlexCommand("refresh-ai-quota")
end

local function quotaWindow(remaining: number)
    local hot = quotaTint(remaining)
    local color = hot or "accent"
    local filled = math.ceil(remaining * 4 / 100)
    local cells = { gap = 1, align = "center" }
    for cell = 1, 4 do
        cells[#cells + 1] = ui.box{ w = 3, h = 8, fill = if cell <= filled then color else color .. "/0.25" }
    end
    return ui.row{ gap = 3, align = "center",
        ui.row(cells), M.text(tostring(remaining), hot or "foreground", 11) }
end

function M.ai(ctx)
    local row = { gap = 8, align = "center" }
    local vars = ctx.data.vars or {}
    for _, provider in AI_PROVIDERS do
        local group = { gap = 4, align = "center" }
        for _, window in provider.windows do
            local used = tonumber(vars["ai." .. provider.id .. "." .. window])
            if used ~= nil then
                group[#group + 1] = quotaWindow(quotaRemaining(used))
            end
        end
        if #group > 0 then
            table.insert(group, 1, M.text(provider.label, "tertiaryAccent", 10, "bold"))
            row[#row + 1] = ui.row(group)
        end
    end
    if #row == 0 then
        return ui.box{ w = 0, h = 0 }
    end
    row.hover = "accent/0.12"
    row.help = "AI quota remaining — click for details, right-click to refresh"
    row.onClick = ui.popout
    row.onRightClick = refreshAIQuota
    return ui.row(row)
end

local function quotaReset(now: number, reset: number?): string
    if reset == nil then
        return "reset time unavailable"
    elseif reset <= now then
        return "reset due"
    end
    local minutes = math.ceil((reset - now) / 60)
    return string.format("resets in %dh %dm", minutes // 60, minutes % 60)
end

function M.aiPopout(ctx)
    local width = look.width
    local panel = { w = width + 28, look.heading("AI Quota", width) }
    local vars = ctx.data.vars or {}
    local now = ctx.data.seconds
    for _, provider in AI_PROVIDERS do
        local prefix = "ai." .. provider.id
        local details = { w = width }
        local tightest: number? = nil
        local tightestLabel = ""
        for _, window in provider.windows do
            local key = prefix .. "." .. window
            local used = tonumber(vars[key])
            if used ~= nil then
                local remaining = quotaRemaining(used)
                local label = AI_WINDOW_LABELS[window]
                if tightest == nil or remaining < tightest then
                    tightest = remaining
                    tightestLabel = label
                end
                details[#details + 1] = ui.row{ w = width - 24, gap = 8,
                    look.text{ text = label, size = 13, color = "tertiaryAccent", grow = 1 },
                    ui.column{ gap = 2, center = false,
                        ui.row{ gap = 8,
                            M.text(string.format("%d%% remaining", remaining), quotaTint(remaining) or "foreground", 13),
                            look.text{ text = string.format("%d%% used", 100 - remaining), size = 11, color = "mutedForeground" } },
                        look.text{ text = quotaReset(now, tonumber(vars[key .. ".resets"])), size = 11, color = "mutedForeground" } } }
            end
        end
        if tightest ~= nil then
            local fetched = tonumber(vars[prefix .. ".fetched"])
            local updated = if fetched then string.format("updated %d min ago", math.max(0, math.floor((now - fetched) / 60)))
                else "update time unavailable"
            panel[#panel + 1] = ui.column{ gap = 4, center = false,
                look.group{ w = width, fill = "accent/0.08",
                    ui.row{ w = width - 24, gap = 16,
                        M.text(string.format("%d%%", tightest), quotaTint(tightest) or "accent", 28, "medium"),
                        ui.column{ gap = 2, center = false,
                            look.text{ text = provider.name, size = 14, weight = "semibold" },
                            look.text{ text = tightestLabel .. " remaining", size = 12, color = "tertiaryAccent" },
                            look.text{ text = updated, size = 11, color = "mutedForeground" } } } },
                look.group(details) }
        end
    end
    if #panel == 1 then
        panel[#panel + 1] = look.group{ w = width,
            look.text{ text = "No quota data", size = 13, color = "mutedForeground" } }
    end
    panel[#panel + 1] = ui.row{ w = width, gap = 8, pad = 6, radius = look.radius(8), hover = look.hover,
        onClick = refreshAIQuota,
        look.glyph{ name = "arrow.clockwise", w = 16, h = 16, color = "accent" },
        look.text{ text = "Refresh", size = 13 } }
    return look.panel(ctx, panel)
end

-- Dim blue uppercase date and glowing cyan time.
function M.clock(ctx)
    local d = ctx.data
    local time = ui.row{ shadow = "accent/0.35", shadowRadius = 4, shadowOffset = { x = 0, y = 0 },
        M.text(d.clock, "accent", 14, "bold") }
    return ui.row{ gap = 8, align = "center",
        M.text(string.upper(d.date), "tertiaryAccent", 12, "semibold"), time }
end

-- Everything in one centered group (secondary monitors).
-- dy nudges the group down: on the Samsung the windows start 5pt below the
-- 32pt bar, so this keeps the readout visually attached to them.
function M.centered(ctx)
    return ui.row{ gap = 14, align = "center", dy = 7,
        M.workspaces(ctx), M.sep(), M.status(ctx), M.sep(), M.clock(ctx) }
end

return M
