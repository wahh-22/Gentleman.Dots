-- Rex keybindings mirroring the Herdr setup (~/.config/herdr/config.toml + Herdr defaults).
-- Prefix: ctrl+a (tmux/Zellij muscle memory). Press it, release, then the key.
-- Mapping: Herdr workspace -> Rex session, tab -> tab, pane -> pane.

local P = "ctrl+a>"

local function bind(keys, action, args)
  rex.bind(P .. keys, action, args)
end

-- Press ctrl+a twice to send a literal ctrl+a to the terminal (shell line start, nested herdr).
bind("ctrl+a", "pane.send_key", { key = "ctrl+a" })

-- General
bind("shift+/", "client.palette.toggle")  -- prefix+?  help / command palette
bind("shift+r", "client.config.reload")   -- prefix+R  reload config
bind("b", "client.sidebar.toggle")        -- prefix+b  toggle sidebar

-- Workspaces (Rex sessions)
bind("shift+n", "session.new")            -- prefix+N  new workspace
bind("shift+w", "session.rename")         -- prefix+W  rename workspace
bind("shift+d", "session.close")          -- prefix+D  close workspace
bind("w", "session.switch")               -- prefix+w  workspace picker
bind("g", "pane.go_to")                   -- prefix+g  navigator
bind("alt+k", "session.previous")         -- prefix+alt+k  previous (agent/workspace)
bind("alt+j", "session.next")             -- prefix+alt+j  next (agent/workspace)

-- Tabs
bind("c", "client.tab.new")               -- prefix+c  new tab
bind("shift+t", "client.tab.rename")      -- prefix+T  rename tab
bind("p", "client.tab.previous")          -- prefix+p  previous tab
bind("n", "client.tab.next")              -- prefix+n  next tab
bind("shift+x", "client.tab.close")       -- prefix+X  close tab
for i = 1, 9 do
  bind(tostring(i), "client.tab.goto", { index = i })      -- prefix+1..9      tab N
  bind("ctrl+" .. i, "client.tab.goto", { index = i })     -- prefix+ctrl+1..9 (herdr focus_agent)
end

-- Panes
bind("shift+p", "pane.rename")            -- prefix+P  rename pane
bind("[", "pane.copy_mode.enter")         -- prefix+[  copy mode
for key, dir in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  bind(key, "pane.focus", { direction = dir })            -- prefix+hjkl  focus
  bind("shift+" .. key, "pane.move", { direction = dir }) -- prefix+HJKL  swap/move
end
bind("tab", "pane.focus_next")            -- prefix+tab        next pane
bind("shift+tab", "pane.focus_previous")  -- prefix+shift+tab  previous pane
bind("v", "pane.split", { direction = "right" })  -- prefix+v  split side by side
bind("-", "pane.split", { direction = "down" })   -- prefix+-  split stacked
bind("x", "pane.close")                   -- prefix+x  close pane
bind("z", "pane.zoom")                    -- prefix+z  zoom

-- Resize mode: prefix+r, then hjkl/arrows (shift = bigger steps), Escape to leave.
bind("r", "client.mode.enter", { name = "resize" })
for _, pair in ipairs({ { "h", "left" }, { "j", "down" }, { "k", "up" }, { "l", "right" },
                        { "left", "left" }, { "down", "down" }, { "up", "up" }, { "right", "right" } }) do
  rex.bind("resize/" .. pair[1], "pane.resize", { direction = pair[2] })
  rex.bind("resize/shift+" .. pair[1], "pane.resize", { direction = pair[2], amount = 15 })
end
rex.bind("resize/enter", "client.mode.exit")
