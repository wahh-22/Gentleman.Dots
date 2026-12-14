--!strict
-- No shortcuts here: OmniWM's default keymap stays as is.

-- Open macOS Notification Center (notifications + widgets such as Stocks and
-- Calendar) by pressing its native shortcut ctrl+option+N (symbolic hotkey 163,
-- set by omniwm.nix). Used by the bar clock widget (shell/gentleman/widgets/
-- clock*), whose right click keeps OmniWM's calendar.
omniwm.command("open-notification-center", function()
    omniwm.launch({
        "/usr/bin/osascript", "-e",
        'tell application "System Events" to key code 45 using {control down, option down}',
    }, function(result)
        if result.status ~= "exited" or result.code ~= 0 then
            omniwm.log("open-notification-center failed:", result.status, result.code, result.stderr, result.error)
        end
    end)
end, { fromWidgets = true }) -- exported so the bar clock widget can invoke it

local published: { [string]: string } = {}
-- Shell vars survive a config reload, so start by treating every known quota
-- key as published: the first refresh unsets any it does not set again (for
-- example a stale marker left by the previous config).
for _, provider in { "claude", "openai", "opencode-go" } do
    published["ai." .. provider .. ".fetched"] = ""
    published["ai." .. provider .. ".stale"] = ""
    for _, window in { "five_hour", "seven_day", "monthly" } do
        published["ai." .. provider .. "." .. window] = ""
        published["ai." .. provider .. "." .. window .. ".resets"] = ""
    end
end

local function refreshAIQuota(force: boolean)
    -- Luau's sandbox does not expose os.getenv. Resolve HOME inside the shell,
    -- keeping the path quoted and the optional flag in a separate argv slot.
    local argv = {
        "/bin/sh", "-c", 'exec /bin/bash "$HOME/.config/omniwm/scripts/ai-quota.sh" "$@"', "ai-quota",
    }
    if force then
        argv[#argv + 1] = "--force"
    end
    omniwm.launch(argv, function(result)
        if result.status ~= "exited" or result.code ~= 0 or result.stdoutTruncated then
            omniwm.log("AI quota refresh failed:", result.status, result.code, result.stderr, result.error)
            return
        end
        if result.stderr ~= "" then
            omniwm.log(result.stderr)
        end

        local readings: { [string]: string } = {}
        for line in string.gmatch(result.stdout, "[^\r\n]+") do
            local provider, fetched = string.match(line, "^([a-z%-]+) fetched_at (%d+)$")
            if provider and fetched then
                readings["ai." .. provider .. ".fetched"] = fetched
                continue
            end

            local provider, reason = string.match(line, "^([a-z%-]+) stale ([a-z_]+)$")
            if provider and reason then
                readings["ai." .. provider .. ".stale"] = reason
                continue
            end

            local provider, window, used, reset = string.match(line, "^([a-z%-]+) ([a-z_]+) (%d+) (%S+)$")
            local percent = tonumber(used)
            if provider and window and used and percent and percent <= 100 then
                local key = "ai." .. provider .. "." .. window
                readings[key] = used
                if reset and string.match(reset, "^%d+$") then
                    readings[key .. ".resets"] = reset
                end
            end
        end
        for key, value in readings do
            omniwm.dispatch("shell", "set", key, value)
        end
        for key in published do
            if readings[key] == nil then
                omniwm.dispatch("shell", "unset", key)
            end
        end
        published = readings
    end)
end

local function pollAIQuota()
    refreshAIQuota(false)
end

omniwm.timer({ afterSeconds = 2 }, pollAIQuota)
omniwm.timer({ everySeconds = 300 }, pollAIQuota)
omniwm.command("refresh-ai-quota", function()
    refreshAIQuota(true)
end, { fromWidgets = true })

-- Pin Discord (left) and WhatsApp (right) on the Mac screen. Both float (see
-- settings.luau appRules) at their ~800pt minimum width, overlapping in the
-- middle like yabai did. OmniWM cannot lock a floating window, so they are
-- snapped back whenever they move or resize, when they open, when monitors
-- change and after wake.
local PINS = {
    ["com.hnc.Discord"] = { x = 2, y = 35, w = 800, h = 920 },
    ["net.whatsapp.WhatsApp"] = { x = 668, y = 35, w = 800, h = 920 },
}
local pinning: { [string]: boolean } = {}
-- Option+Return (OmniWM fullscreen) is the only allowed change: pinning pauses
-- while a pinned app is fullscreen and restores the pin when it leaves.
local fullscreen: { [string]: boolean } = {}

-- Full Mac working area used by Option+Return on a pinned app.
local FULL = { x = 2, y = 35, w = 1466, h = 920 }

local function place(bundleId: string, p)
    if p == nil or pinning[bundleId] then
        return
    end
    pinning[bundleId] = true
    omniwm.launch({
        "/usr/bin/osascript", "-e",
        -- Only the main window (>= 600pt wide); popups and call toasts are left alone.
        string.format('tell application "System Events" to tell (first process whose bundle identifier is "%s")\n'
            .. 'repeat with w in windows\n'
            .. 'if item 1 of (get size of w) >= 600 then\n'
            .. 'set position of w to {%d, %d}\nset size of w to {%d, %d}\nexit repeat\n'
            .. 'end if\nend repeat\nend tell', bundleId, p.x, p.y, p.w, p.h),
    }, function(result)
        pinning[bundleId] = false
        if result.status ~= "exited" or result.code ~= 0 then
            omniwm.log("pin failed:", bundleId, result.status, result.code, result.stderr, result.error)
        end
    end)
end

local function pin(bundleId: string)
    place(bundleId, PINS[bundleId])
end

local function pinAll()
    for bundleId in PINS do
        pin(bundleId)
    end
end

local pinned = { bundleId = { "com.hnc.Discord", "net.whatsapp.WhatsApp" } }

local function offPin(event)
    local p = event.bundleId and PINS[event.bundleId]
    if p == nil or fullscreen[event.bundleId] then
        return
    end
    local f = event.frame
    if f.width < 600 and f.height < 400 then
        return -- popup / toast, not the main window
    end
    if math.abs(f.x - p.x) > 2 or math.abs(f.y - p.y) > 2 or math.abs(f.width - p.w) > 2 or math.abs(f.height - p.h) > 2 then
        pin(event.bundleId)
    end
end

omniwm.on("window.moved", offPin, { filter = pinned })
omniwm.on("window.resized", offPin, { filter = pinned })
omniwm.on("window.fullscreen", function(event)
    if event.bundleId == nil or PINS[event.bundleId] == nil then
        return
    end
    fullscreen[event.bundleId] = event.fullscreen
    if not event.fullscreen then
        omniwm.timer({ afterSeconds = 0.5 }, function() pin(event.bundleId) end)
    end
end, { filter = pinned })
omniwm.on("window.open", function(event)
    omniwm.timer({ afterSeconds = 2 }, function() pin(event.bundleId) end)
end, { filter = pinned })
omniwm.on("monitor.added", function() omniwm.timer({ afterSeconds = 3 }, pinAll) end)
omniwm.on("monitor.removed", function() omniwm.timer({ afterSeconds = 3 }, pinAll) end)
omniwm.on("system.wake", function() omniwm.timer({ afterSeconds = 3 }, pinAll) end)

-- Option+Return: OmniWM's toggleFullscreen ignores floating windows, so pinned
-- apps get their own fullscreen (pin paused) and return to their pin on the
-- second press. Every other window keeps OmniWM's toggleFullscreen.
omniwm.keymap.set("Option+Return", function(ctx)
    local bundleId = ctx.bundleId
    if bundleId ~= nil and PINS[bundleId] ~= nil then
        if fullscreen[bundleId] then
            fullscreen[bundleId] = false
            pin(bundleId)
        else
            fullscreen[bundleId] = true
            place(bundleId, FULL)
        end
    else
        omniwm.dispatch(omniwm.cmd.toggleFullscreen())
    end
end)

-- Option+Shift+1..9: send the focused window to workspace N and follow it there
-- (OmniWM's moveToWorkspace stays on the current workspace). The Settings
-- bindings for moveToWorkspace.0-8 are unassigned to avoid override notices.
for n = 1, 9 do
    omniwm.keymap.set("Option+Shift+" .. n, function()
        omniwm.dispatch(omniwm.cmd.moveToWorkspace(n))
        omniwm.dispatch(omniwm.cmd.switchWorkspace(n))
    end)
end
