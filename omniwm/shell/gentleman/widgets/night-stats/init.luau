local guard = require("../lib/guard")
local buttons = require("../lib/bar-buttons")

render = guard.render("night-stats", false, buttons.stats)
