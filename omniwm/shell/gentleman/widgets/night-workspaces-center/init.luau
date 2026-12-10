-- Night City center lane: on secondary monitors (Samsung) the workspaces start
-- the centered group, followed by a // and the *-center status widgets.
-- Empty on the Mac bar.
local night = require("../lib/night")

function render(ctx)
    if night.isMainBar(ctx) then
        return ui.box{ w = 0, h = 0 }
    end
    return night.workspaces(ctx)
end
