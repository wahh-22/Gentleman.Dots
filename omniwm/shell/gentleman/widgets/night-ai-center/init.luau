local guard = require("../lib/guard")
local buttons = require("../lib/bar-buttons")

render = guard.render("night-ai-center", true, buttons.ai)
popout = guard.popout("night-ai-center", buttons.ai)
