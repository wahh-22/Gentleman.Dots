-- SPDX-License-Identifier: GPL-2.0-only
-- Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

local wifi = require("../lib/wifi")

function render(ctx)
    return wifi.bar(ctx)
end

function popout(ctx)
    return wifi.popout(ctx)
end

-- gentleman profile: copy of OmniWM's default "wifi" widget. Secondary monitors only (centered group).
do
    local night = require("../lib/night")
    local inner = render
    function render(ctx)
        if night.isMainBar(ctx) then
            return ui.box{ w = 0, h = 0 }
        end
        return inner(ctx)
    end
end
