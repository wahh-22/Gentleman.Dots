local guard = require("../lib/guard")
local buttons = require("../lib/bar-buttons")

render = guard.render("night-ai", false, buttons.ai)
popout = guard.popout("night-ai", buttons.ai)
