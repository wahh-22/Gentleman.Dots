--!strict
-- Custom commands only: no shortcuts here, OmniWM's default keymap stays as is.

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
