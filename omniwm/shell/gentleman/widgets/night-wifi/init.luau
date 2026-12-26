local guard = require("../lib/guard")
local buttons = require("../lib/bar-buttons")

render = guard.render("night-wifi", false, buttons.wifi)
