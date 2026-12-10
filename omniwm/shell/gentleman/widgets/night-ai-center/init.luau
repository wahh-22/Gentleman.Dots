-- Night City quota readout, centered group: only on secondary bars.
local night = require("../lib/night")

function render(ctx)
    if night.isMainBar(ctx) then
        return ui.box{ w = 0, h = 0 }
    end
    return ui.row{ gap = 10, align = "center", night.sep(), night.ai(ctx) }
end

function popout(ctx)
    return night.aiPopout(ctx)
end
