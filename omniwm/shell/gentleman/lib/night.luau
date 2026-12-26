-- Night City (cyberpunk) shared pieces for the gentleman profile widgets.
-- Palette roles come from themes/gentleman-blue.luau:
--   accent = cyan #5CE1FF, tertiaryAccent = blue #347AFF, foreground = #DBE9FF.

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
            -- Thin dim-cyan rule between workspaces (// separates sections).
            row[#row + 1] = ui.box{ w = 1, h = 14, fill = "accent/0.35" }
        end
        row[#row + 1] = chip
    end
    return ui.row(row)
end

-- Blue // separator between bar sections (workspaces, AI, stats, system, clock).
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

-- login: how to renew the credential the fetch script reads (it never renews it).
local AI_PROVIDERS = {
    { id = "claude", label = "CLA", name = "Claude", windows = { "five_hour", "seven_day" },
        login = "Run claude to renew it" },
    { id = "openai", label = "GPT", name = "OpenAI Codex", windows = { "five_hour", "seven_day" },
        login = "Run codex to renew it" },
    { id = "opencode-go", label = "OC", name = "OpenCode Go", windows = { "five_hour", "seven_day", "monthly" },
        login = "Run opencode auth login" },
}

-- Why a provider's snapshot is stale (ai.<id>.stale, set by scripts/ai-quota.sh):
-- the bar tag, what happened and what to do ("login" uses the provider's hint).
local AI_STALE = {
    auth = { tag = "AUTH", what = "Sign-in expired or rejected", fix = "login" },
    no_credentials = { tag = "LOGIN", what = "No saved sign-in found", fix = "login" },
    permission = { tag = "DENIED", what = "Access denied by the provider (403)", fix = "Check the account's plan." },
    rate_limit = { tag = "LIMIT", what = "Rate limited by the provider (429)", fix = "Nothing to do; retries by itself in 15 min." },
    network = { tag = "NET", what = "Could not reach the provider", fix = "Check the connection; retries every 5 min." },
    service = { tag = "SERVICE", what = "Provider service error", fix = "Nothing to do; retries every 5 min." },
    invalid = { tag = "FORMAT", what = "Unexpected usage reply", fix = "The usage API changed; update ai-quota-fetch.sh." },
    old = { tag = "OLD", what = "Not refreshed recently", fix = "Press Refresh; if it stays, check OmniWM's log." },
}

local function staleInfo(vars, provider)
    local reason = vars["ai." .. provider.id .. ".stale"]
    if reason == nil then
        return nil
    end
    local info = AI_STALE[reason] or AI_STALE.old
    return { tag = info.tag, what = info.what, fix = if info.fix == "login" then provider.login .. ", then Refresh." else info.fix }
end

local AI_WINDOW_LABELS = { five_hour = "5h", seven_day = "Week", monthly = "Month" }
-- Short window tags shown in the bar next to each percentage.
local AI_BAR_LABELS = { five_hour = "5H", seven_day = "WK", monthly = "MO" }

-- Provider logos (Simple Icons, CC0, 24x24 viewBox), drawn in Night City blue.
local AI_ICONS = {
    ["claude"] = "m4.7144 15.9555 4.7174-2.6471.079-.2307-.079-.1275h-.2307l-.7893-.0486-2.6956-.0729-2.3375-.0971-2.2646-.1214-.5707-.1215-.5343-.7042.0546-.3522.4797-.3218.686.0608 1.5179.1032 2.2767.1578 1.6514.0972 2.4468.255h.3886l.0546-.1579-.1336-.0971-.1032-.0972L6.973 9.8356l-2.55-1.6879-1.3356-.9714-.7225-.4918-.3643-.4614-.1578-1.0078.6557-.7225.8803.0607.2246.0607.8925.686 1.9064 1.4754 2.4893 1.8336.3643.3035.1457-.1032.0182-.0728-.164-.2733-1.3539-2.4467-1.445-2.4893-.6435-1.032-.17-.6194c-.0607-.255-.1032-.4674-.1032-.7285L6.287.1335 6.6997 0l.9957.1336.419.3642.6192 1.4147 1.0018 2.2282 1.5543 3.0296.4553.8985.2429.8318.091.255h.1579v-.1457l.1275-1.706.2368-2.0947.2307-2.6957.0789-.7589.3764-.9107.7468-.4918.5828.2793.4797.686-.0668.4433-.2853 1.8517-.5586 2.9021-.3643 1.9429h.2125l.2429-.2429.9835-1.3053 1.6514-2.0643.7286-.8196.85-.9046.5464-.4311h1.0321l.759 1.1293-.34 1.1657-1.0625 1.3478-.8804 1.1414-1.2628 1.7-.7893 1.36.0729.1093.1882-.0183 2.8535-.607 1.5421-.2794 1.8396-.3157.8318.3886.091.3946-.3278.8075-1.967.4857-2.3072.4614-3.4364.8136-.0425.0304.0486.0607 1.5482.1457.6618.0364h1.621l3.0175.2247.7892.522.4736.6376-.079.4857-1.2142.6193-1.6393-.3886-3.825-.9107-1.3113-.3279h-.1822v.1093l1.0929 1.0686 2.0035 1.8092 2.5075 2.3314.1275.5768-.3218.4554-.34-.0486-2.2039-1.6575-.85-.7468-1.9246-1.621h-.1275v.17l.4432.6496 2.3436 3.5214.1214 1.0807-.17.3521-.6071.2125-.6679-.1214-1.3721-1.9246L14.38 17.959l-1.1414-1.9428-.1397.079-.674 7.2552-.3156.3703-.7286.2793-.6071-.4614-.3218-.7468.3218-1.4753.3886-1.9246.3157-1.53.2853-1.9004.17-.6314-.0121-.0425-.1397.0182-1.4328 1.9672-2.1796 2.9446-1.7243 1.8456-.4128.164-.7164-.3704.0667-.6618.4008-.5889 2.386-3.0357 1.4389-1.882.929-1.0868-.0062-.1579h-.0546l-6.3385 4.1164-1.1293.1457-.4857-.4554.0608-.7467.2307-.2429 1.9064-1.3114Z",
    ["openai"] = "M22.2819 9.8211a5.9847 5.9847 0 0 0-.5157-4.9108 6.0462 6.0462 0 0 0-6.5098-2.9A6.0651 6.0651 0 0 0 4.9807 4.1818a5.9847 5.9847 0 0 0-3.9977 2.9 6.0462 6.0462 0 0 0 .7427 7.0966 5.98 5.98 0 0 0 .511 4.9107 6.051 6.051 0 0 0 6.5146 2.9001A5.9847 5.9847 0 0 0 13.2599 24a6.0557 6.0557 0 0 0 5.7718-4.2058 5.9894 5.9894 0 0 0 3.9977-2.9001 6.0557 6.0557 0 0 0-.7475-7.0729zm-9.022 12.6081a4.4755 4.4755 0 0 1-2.8764-1.0408l.1419-.0804 4.7783-2.7582a.7948.7948 0 0 0 .3927-.6813v-6.7369l2.02 1.1686a.071.071 0 0 1 .038.052v5.5826a4.504 4.504 0 0 1-4.4945 4.4944zm-9.6607-4.1254a4.4708 4.4708 0 0 1-.5346-3.0137l.142.0852 4.783 2.7582a.7712.7712 0 0 0 .7806 0l5.8428-3.3685v2.3324a.0804.0804 0 0 1-.0332.0615L9.74 19.9502a4.4992 4.4992 0 0 1-6.1408-1.6464zM2.3408 7.8956a4.485 4.485 0 0 1 2.3655-1.9728V11.6a.7664.7664 0 0 0 .3879.6765l5.8144 3.3543-2.0201 1.1685a.0757.0757 0 0 1-.071 0l-4.8303-2.7865A4.504 4.504 0 0 1 2.3408 7.872zm16.5963 3.8558L13.1038 8.364 15.1192 7.2a.0757.0757 0 0 1 .071 0l4.8303 2.7913a4.4944 4.4944 0 0 1-.6765 8.1042v-5.6772a.79.79 0 0 0-.407-.667zm2.0107-3.0231l-.142-.0852-4.7735-2.7818a.7759.7759 0 0 0-.7854 0L9.409 9.2297V6.8974a.0662.0662 0 0 1 .0284-.0615l4.8303-2.7866a4.4992 4.4992 0 0 1 6.6802 4.66zM8.3065 12.863l-2.02-1.1638a.0804.0804 0 0 1-.038-.0567V6.0742a4.4992 4.4992 0 0 1 7.3757-3.4537l-.142.0805L8.704 5.459a.7948.7948 0 0 0-.3927.6813zm1.0976-2.3654l2.602-1.4998 2.6069 1.4998v2.9994l-2.5974 1.4997-2.6067-1.4997Z",
    ["opencode-go"] = "M22 24H2V0h20zM17 4.8H7v14.4h10z",
}

local function providerIcon(id: string, size: number)
    return ui.path{ w = size, h = size, viewBox = { 0, 0, 24, 24 }, d = AI_ICONS[id], fill = "tertiaryAccent" }
end

local function quotaRemaining(used: number): number
    return math.clamp(100 - used, 0, 100)
end

-- Quota shows usage: yellow from 70% used, red from 90% (same as CPU/memory).
local function quotaTint(used: number): string?
    return M.usageTint(used)
end

local function refreshAIQuota()
    omniwm.invokeFlexCommand("refresh-ai-quota")
end

-- Shared Night City meter: a lead (blue tag or icon), 4 cells and the value.
-- `hot` is nil (base color), "warning" or "error". The value keeps a fixed
-- width (reserve) so the bar does not shift when the numbers change.
-- opts: color (cells when not hot, default cyan accent), suffix ("%"), icon
-- (element shown instead of the tag).
function M.meter(tag: string?, value: number, hot: string?, opts: { [string]: any }?)
    local o = opts or {}
    local color = hot or o.color or "accent"
    local suffix = o.suffix or ""
    local filled = math.ceil(math.clamp(value, 0, 100) * 4 / 100)
    local cells = { gap = 1, align = "center" }
    for cell = 1, 4 do
        cells[#cells + 1] = ui.box{ w = 3, h = 8, fill = if cell <= filled then color else color .. "/0.25" }
    end
    local lead = o.icon or M.text(tag or "", "tertiaryAccent", 9, "bold")
    return ui.row{ gap = 3, align = "center", lead, ui.row(cells),
        ui.text{ text = tostring(math.round(value)) .. suffix, color = hot or "foreground", font = M.FONT,
            size = 11, weight = "semibold", reserve = "100" .. suffix } }
end

-- Usage meters (CPU, memory): yellow from 70%, red from 90%.
function M.usageTint(used: number): string?
    return if used >= 90 then "error" elseif used >= 70 then "warning" else nil
end

-- Stale readings are drawn muted (no usage tint) so they are not trusted.
local function quotaWindow(used: number, tag: string, stale: boolean)
    return M.meter(tag, used, if stale then "mutedForeground" else quotaTint(used))
end

-- Thin dim-blue vertical rule between providers.
local function providerDivider()
    return ui.box{ w = 1, h = 14, fill = "tertiaryAccent/0.45" }
end

function M.ai(ctx, protect)
    local row = { gap = 12, align = "center" }
    local vars = ctx.data.vars or {}
    local anyStale = false
    for _, provider in AI_PROVIDERS do
        local group = { gap = 6, align = "center" }
        local stale = staleInfo(vars, provider)
        for _, window in provider.windows do
            -- The monthly window is only shown in the detail popout.
            local used = if window == "monthly" then nil else tonumber(vars["ai." .. provider.id .. "." .. window])
            if used ~= nil then
                group[#group + 1] = quotaWindow(math.clamp(used, 0, 100), AI_BAR_LABELS[window], stale ~= nil)
            end
        end
        if #group > 0 then
            table.insert(group, 1, providerIcon(provider.id, 16))
            if stale then
                anyStale = true
                group[#group + 1] = M.text("!" .. stale.tag, "warning", 9, "bold")
            end
            if #row > 0 then
                row[#row + 1] = providerDivider()
            end
            row[#row + 1] = ui.row(group)
        end
    end
    if #row == 0 then
        return ui.box{ w = 0, h = 0 }
    end
    row.hover = "accent/0.12"
    row.help = if anyStale then "AI quota — some readings are stale (!); click to see why, right-click to refresh"
        else "AI quota used — click for details, right-click to refresh"
    row.onClick = ui.popout
    row.onRightClick = protect(refreshAIQuota)
    return ui.row(row)
end

local function quotaReset(now: number, reset: number?): string
    if reset == nil then
        return "renewal time unavailable"
    end
    local when = os.date("%a %d %b %H:%M", reset)
    if reset <= now then
        return "renews " .. when .. " · due"
    end
    local minutes = math.ceil((reset - now) / 60)
    local days, hours, mins = minutes // 1440, (minutes % 1440) // 60, minutes % 60
    local left = if days > 0 then string.format("%dd %dh", days, hours) else string.format("%dh %dm", hours, mins)
    return "renews " .. when .. " · in " .. left
end

function M.aiPopout(ctx, protect)
    local look = require("./look")
    local width = look.width
    local panel = { w = width + 28, look.heading("AI Quota", width) }
    local vars = ctx.data.vars or {}
    local now = ctx.data.seconds
    for _, provider in AI_PROVIDERS do
        local prefix = "ai." .. provider.id
        local stale = staleInfo(vars, provider)
        local details = { w = width }
        local tightest: number? = nil
        local tightestLabel = ""
        for _, window in provider.windows do
            local key = prefix .. "." .. window
            local used = tonumber(vars[key])
            if used ~= nil then
                local remaining = quotaRemaining(used)
                local usedPct = 100 - remaining
                local label = AI_WINDOW_LABELS[window]
                if tightest == nil or usedPct > tightest then
                    tightest = usedPct
                    tightestLabel = label
                end
                details[#details + 1] = ui.row{ w = width - 24, gap = 8,
                    look.text{ text = label, size = 13, color = "tertiaryAccent", grow = 1 },
                    ui.column{ gap = 2, center = false,
                        ui.row{ gap = 8,
                            M.text(string.format("%d%% used", usedPct),
                                if stale then "mutedForeground" else quotaTint(usedPct) or "foreground", 13),
                            look.text{ text = string.format("%d%% remaining", remaining), size = 11, color = "mutedForeground" } },
                        look.text{ text = quotaReset(now, tonumber(vars[key .. ".resets"])), size = 11, color = "mutedForeground" } } }
            end
        end
        if tightest ~= nil then
            local fetched = tonumber(vars[prefix .. ".fetched"])
            local updated = if fetched then string.format("updated %d min ago", math.max(0, math.floor((now - fetched) / 60)))
                else "update time unavailable"
            local card = { gap = 4, center = false }
            if stale then
                -- Say what failed and what to do above the old numbers.
                card[#card + 1] = look.group{ w = width, fill = "warning/0.10",
                    ui.column{ w = width - 24, gap = 2, center = false,
                        M.text("STALE · " .. stale.what, "warning", 11, "bold"),
                        look.text{ text = stale.fix, size = 11, color = "warning" } } }
            end
            card[#card + 1] = look.group{ w = width, fill = "accent/0.08",
                ui.row{ w = width - 24, gap = 16,
                    M.text(string.format("%d%%", tightest),
                        if stale then "mutedForeground" else quotaTint(tightest) or "accent", 28, "medium"),
                    ui.column{ gap = 2, center = false,
                        ui.row{ gap = 6, align = "center", providerIcon(provider.id, 16),
                            look.text{ text = provider.name, size = 14, weight = "semibold" } },
                        look.text{ text = tightestLabel .. " used", size = 12, color = "tertiaryAccent" },
                        look.text{ text = updated, size = 11, color = "mutedForeground" } } } }
            card[#card + 1] = look.group(details)
            panel[#panel + 1] = ui.column(card)
        end
    end
    if #panel == 1 then
        panel[#panel + 1] = look.group{ w = width,
            look.text{ text = "No quota data", size = 13, color = "mutedForeground" } }
    end
    panel[#panel + 1] = ui.row{ w = width, gap = 8, pad = 6, radius = look.radius(8), hover = look.hover,
        onClick = protect(refreshAIQuota),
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
