-- Keep failures inside the widget so OmniWM never has to replace its bar slot.
local M = {}
local logged = {}

local function report(name, err)
    if not logged[name] then
        logged[name] = true
        print("[gentleman] " .. name .. ": " .. tostring(err))
    end
end

local function protect(name)
    return function(action)
        assert(type(action) == "function", "widget action unavailable")
        return function(...)
            local ok, err = pcall(action, ...)
            if not ok then
                report(name, err)
            end
        end
    end
end

-- Last resort when even the basic ui.* elements of a fallback fail.
local function safely(fallback)
    local ok, element = pcall(fallback)
    return if ok then element else ui.box{ w = 0, h = 0 }
end

function M.render(name, center, button)
    local action = protect(name)
    return function(ctx)
        local ok, element = pcall(function()
            local night = require("./night")
            if night.isMainBar(ctx) == center then
                return ui.box{ w = 0, h = 0 }
            end
            return button.draw(ctx, button, action)
        end)
        if ok and type(element) == "table" then
            return element
        end
        report(name, if ok then "render did not return a UI element" else element)
        return safely(function()
            local icon = if button.symbol
                then ui.symbol{ name = button.symbol, size = 15, color = "tertiaryAccent" }
                else ui.text{ text = "◢", font = "Kode Mono", size = 12, color = "accent" }
            return ui.row{ pad = 4, radius = 4, hover = "accent/0.12", help = name .. " unavailable — see OmniWM's log",
                onClick = if button.popout then ui.popout elseif button.click then action(button.click) else button.onClick,
                onRightClick = button.onRightClick, icon }
        end)
    end
end

function M.popout(name, button)
    local action = protect(name)
    return function(ctx)
        local ok, element = pcall(button.popout, ctx, action)
        if ok and type(element) == "table" then
            return element
        end
        report(name, if ok then "popout did not return a UI element" else element)
        return safely(function()
            return ui.row{ pad = 12,
                ui.text{ text = "Details unavailable — see OmniWM's log", font = "Kode Mono", color = "tertiaryAccent" } }
        end)
    end
end

return M
