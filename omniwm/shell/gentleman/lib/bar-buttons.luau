-- SPDX-License-Identifier: GPL-2.0-only
-- Status button layouts adapted from OmniWM (Copyright (C) 2026 OmniNull).
-- Draw only the Night City bar buttons. OmniWM owns the system popouts.
local M = {}

local function section(element)
    local night = require("./night")
    return ui.row{ gap = 10, align = "center", night.sep(), element }
end

M.volume = {
    symbol = "speaker.wave.2.fill",
    onClick = "shell toggle volume",
    draw = function(ctx, button, protect)
        local look = require("./look")
        local audio = require("./audio")
        local state = audio.state(ctx)
        local scale = look.scale(ctx)
        local vertical = ctx.data.bar.style.vertical
        return look.bar(ctx, { onClick = button.onClick, onScroll = protect(audio.scroll), help = "Volume",
            gap = if vertical then 1 else 5 * scale,
            look.barGlyph(ctx, { name = state.symbol, size = 14 * scale }),
            if state.volume then look.text{ text = if vertical then tostring(state.volume) else state.percent,
                size = (if vertical then 10 else 13) * scale,
                reserve = if vertical then "100" else ctx.format.percent(1) } else nil })
    end,
}

M.wifi = {
    symbol = "wifi",
    onClick = "shell toggle wifi",
    draw = function(ctx, button)
        local look = require("./look")
        local wifi = require("./wifi")
        local state = wifi.state(ctx)
        if not state then
            return ui.box{ w = 0, h = 0 }
        end
        return look.bar(ctx, { onClick = button.onClick, help = state.help,
            wifi.glyph(state, look.px(ctx, "barSymbol")) })
    end,
}

M.batteryDetails = {
    symbol = "battery.100percent",
    onClick = "shell toggle battery-details",
    draw = function(ctx, button)
        local look = require("./look")
        local battery = require("./battery")
        local state = battery.state(ctx)
        if not state then
            return ui.box{ w = 0, h = 0 }
        end
        local scale = look.scale(ctx)
        local props = { onClick = button.onClick, help = state.percent }
        if ctx.data.bar.style.vertical then
            props.gap = scale
            props.pad = 2 * scale
            props[1] = battery.cell(state, 17 * scale, 10 * scale)
            props[2] = look.text{ text = state.text, size = 10 * scale }
        elseif state.mode == "inside" then
            props[1] = battery.cell(state, 30 * scale, 15 * scale, state.text)
        else
            props[1] = battery.cell(state, 23 * scale, 12 * scale)
            if state.mode == "beside" then
                props[2] = look.text{ text = state.percent, size = 13 * scale, reserve = state.reserve }
            end
        end
        return look.bar(ctx, props)
    end,
}

M.controlCenter = {
    symbol = "switch.2",
    onClick = "shell toggle control-center",
    draw = function(ctx, button)
        local look = require("./look")
        return look.bar(ctx, { onClick = button.onClick, help = "Control Center",
            look.barGlyph(ctx, { name = button.symbol, size = 14 * look.scale(ctx) }) })
    end,
}

M.stats = {
    symbol = "cpu",
    onClick = "shell toggle stats",
    draw = function(ctx, button)
        local look = require("./look")
        local stats = require("./stats")
        local night = require("./night")
        local state = stats.state(ctx)
        local vertical = ctx.data.bar.style.vertical
        local scale = look.scale(ctx)
        local props = { onClick = button.onClick, gap = (if vertical then 6 else 12) * scale }
        for index, entry in state.meters do
            if index > 1 and not vertical then
                props[#props + 1] = ui.box{ w = 1, h = 14, fill = "secondaryAccent/0.45" }
            end
            local color = if entry.hot then "warning" else "accent"
            local meter
            if state.variant == "gauge" then
                meter = stats.gauge(entry.value, 22 * scale, color,
                    look.text{ text = tostring(math.round(entry.value)), size = 10 * scale, weight = "medium" })
            else
                local glyph = look.barGlyph(ctx, { name = entry.symbol, size = 14 * scale })
                if vertical then
                    meter = ui.column{ gap = scale, glyph, look.text{ text = tostring(entry.value), size = 10 * scale } }
                elseif state.variant == "graph" then
                    meter = ui.row{ gap = 5 * scale, glyph, stats.sparkline(entry.history, 34 * scale, 16 * scale, color),
                        look.text{ text = ctx.format.percent(entry.value / 100), size = 13 * scale,
                            reserve = ctx.format.percent(1) } }
                else
                    meter = night.meter(nil, entry.value, night.usageTint(entry.value),
                        { icon = glyph, color = "secondaryAccent", suffix = "%" })
                end
            end
            props[#props + 1] = meter
        end
        return section(look.bar(ctx, props))
    end,
}

M.clock = {
    symbol = "calendar",
    click = function() omniwm.invokeFlexCommand("open-notification-center") end,
    onRightClick = "shell toggle clock",
    draw = function(ctx, button, protect)
        local look = require("./look")
        local data = ctx.data
        local settings = data.settings or {}
        local scale = look.scale(ctx)
        local props = { onClick = protect(button.click), onRightClick = button.onRightClick }
        if data.bar.style.vertical then
            local hour, minute, meridiem = string.match(string.gsub(data.clock, "\u{202F}", " "), "^(%d+)[:.](%d%d)%s*(%a*)$")
            if not hour then
                hour, minute, meridiem = os.date("%H"), os.date("%M"), ""
            end
            props.gap = 0
            props.pad = 2 * scale
            if settings.icon == true then
                props[#props + 1] = look.glyph{ name = "calendar", size = 12 * scale }
            end
            props[#props + 1] = look.text{ text = string.format("%02d", tonumber(hour)), size = 11 * scale, weight = "medium" }
            props[#props + 1] = look.text{ text = minute, size = 11 * scale }
            if meridiem ~= "" then
                props[#props + 1] = look.text{ text = string.lower(meridiem), size = 9 * scale, color = "secondaryForeground" }
            end
        else
            props.gap = 8 * scale
            if settings.icon == true then
                props[#props + 1] = look.barGlyph(ctx, { name = "calendar" })
            end
            if settings.date ~= false then
                props[#props + 1] = look.text{ text = string.upper(data.date), size = 12 * scale,
                    color = "tertiaryAccent", weight = "semibold" }
            end
            props[#props + 1] = ui.row{ shadow = "accent/0.3", shadowRadius = 4, shadowOffset = { x = 0, y = 0 },
                look.text{ text = data.clock, size = 14 * scale, weight = "bold", color = "accent", reserve = "00:00 PM" } }
            props[#props + 1] = look.text{ text = "◣", size = 12 * scale, weight = "bold", color = "tertiaryAccent" }
        end
        return section(look.bar(ctx, props))
    end,
}

M.ai = {
    symbol = "sparkles",
    draw = function(ctx, _, protect)
        local night = require("./night")
        return section(night.ai(ctx, protect))
    end,
    popout = function(ctx, protect)
        return require("./night").aiPopout(ctx, protect)
    end,
}

M.keys = {
    symbol = "keyboard",
    draw = function(ctx)
        return require("./keys").button(ctx)
    end,
    popout = function(ctx)
        return require("./keys").popout(ctx)
    end,
}

M.workspaces = {
    draw = function(ctx)
        return require("./night").workspaces(ctx)
    end,
}

return M
