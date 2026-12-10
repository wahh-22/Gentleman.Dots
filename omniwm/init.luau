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
