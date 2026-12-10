-- SPDX-License-Identifier: GPL-2.0-only
-- Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

local look = require("../lib/look")
local calendar = require("../lib/calendar")

local function parts(ctx)
    local data = ctx.data
    local hour, minute, meridiem = string.match(string.gsub(data.clock, "\u{202F}", " "), "^(%d+)[:.](%d%d)%s*(%a*)$")
    if not hour then
        hour, minute, meridiem = os.date("%H"), os.date("%M"), ""
    end
    return { time = data.clock, date = data.date, hour = string.format("%02d", tonumber(hour)), minute = minute,
        meridiem = if meridiem ~= "" then string.lower(meridiem) else nil,
        showDate = ctx.select("settings", "date") ~= false, showIcon = ctx.select("settings", "icon") == true }
end

function render(ctx)
    local m = parts(ctx)
    -- Left click: macOS Notification Center (init.luau command). Right click: OmniWM calendar.
    local behaviour = {
        onClick = function() omniwm.invokeFlexCommand("open-notification-center") end,
        onRightClick = ui.popout,
    }
    local button = look.clockBar and look.clockBar(ctx, m)
    if not button then
        local scale = look.scale(ctx)
        local props = table.clone(behaviour)
        if ctx.data.bar.style.vertical then
            props.gap = 0
            props.pad = 2 * scale
            if m.showIcon then
                props[#props + 1] = look.glyph{ name = "calendar", size = 12 * scale }
            end
            props[#props + 1] = look.text{ text = m.hour, size = 11 * scale, weight = "medium" }
            props[#props + 1] = look.text{ text = m.minute, size = 11 * scale }
            if m.meridiem then
                props[#props + 1] = look.text{ text = m.meridiem, size = 9 * scale, color = "secondaryForeground" }
            end
        else
            props.gap = 8 * scale
            if m.showIcon then
                props[#props + 1] = look.barGlyph(ctx, { name = "calendar" })
            end
            if m.showDate then
                props[#props + 1] = look.text{ text = string.upper(m.date), size = 12 * scale, color = "tertiaryAccent", weight = "semibold" }
            end
            -- Soft neon glow on the time, then the HUD end marker.
            props[#props + 1] = ui.row{ shadow = "accent/0.3", shadowRadius = 4, shadowOffset = { x = 0, y = 0 },
                look.text{ text = m.time, size = 14 * scale, weight = "bold", color = "accent", reserve = "00:00 PM" } }
            props[#props + 1] = look.text{ text = "◣", size = 12 * scale, weight = "bold", color = "tertiaryAccent" }
        end
        button = look.bar(ctx, props)
    end
    for key, value in behaviour do
        button[key] = value
    end
    return button
end

function popout(ctx)
    return calendar.popout(ctx)
end

-- gentleman profile: copy of OmniWM's default "clock" widget. Secondary monitors only (centered group).
do
    local night = require("../lib/night")
    local inner = render
    function render(ctx)
        if night.isMainBar(ctx) then
            return ui.box{ w = 0, h = 0 }
        end
        -- Section separator: // before this widget.
        return ui.row{ gap = 10, align = "center", night.sep(), inner(ctx) }
    end
end
