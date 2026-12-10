-- Night City workspaces, left lane: drawn only on the Mac bar.
-- The Samsung bar uses night-workspaces-center instead.
local night = require("../lib/night")

function render(ctx)
    if not night.isMainBar(ctx) then
        return ui.box{ w = 0, h = 0 }
    end
    return night.workspaces(ctx)
end
