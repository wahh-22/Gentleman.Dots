local guard = require("../lib/guard")
local buttons = require("../lib/bar-buttons")

render = guard.render("night-volume-center", true, buttons.volume)
