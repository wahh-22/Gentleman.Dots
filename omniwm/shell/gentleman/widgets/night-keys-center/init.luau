local guard = require("../lib/guard")
local buttons = require("../lib/bar-buttons")

render = guard.render("night-keys-center", true, buttons.keys)
popout = guard.popout("night-keys-center", buttons.keys)
