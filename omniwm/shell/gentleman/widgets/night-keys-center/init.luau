-- OmniWM shortcut cheat sheet, centered group: only on secondary bars.
local night = require("../lib/night")
local keys = require("../lib/keys")

function render(ctx)
    if night.isMainBar(ctx) then
        return ui.box{ w = 0, h = 0 }
    end
    return keys.button(ctx)
end

function popout(ctx)
    return keys.popout(ctx)
end
