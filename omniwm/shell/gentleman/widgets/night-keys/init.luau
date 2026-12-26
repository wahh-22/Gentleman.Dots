local guard = require("../lib/guard")
local buttons = require("../lib/bar-buttons")

render = guard.render("night-keys", false, buttons.keys)
popout = guard.popout("night-keys", buttons.keys)
