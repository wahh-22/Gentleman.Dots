-- Night City quota readout, trailing lane: only on the Mac bar.
local night = require("../lib/night")

function render(ctx)
    if not night.isMainBar(ctx) then
        return ui.box{ w = 0, h = 0 }
    end
    return night.ai(ctx)
end

function popout(ctx)
    return night.aiPopout(ctx)
end
