local guard = require("../lib/guard")
local buttons = require("../lib/bar-buttons")

render = guard.render("night-workspaces-center", true, buttons.workspaces)
