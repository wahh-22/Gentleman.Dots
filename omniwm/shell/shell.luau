-- Gentleman profile: Night City blue with a cyberpunk neon accent.
-- The gentleman profile provides the theme and custom widgets.
return {
    profile = "gentleman",
    profiles = {
        gentleman = {
            theme = "gentleman-blue",

            -- Mac: workspaces on the left and quota/system status on the right.
            -- Samsung: workspaces, quota and status in one centered group.
            leading = { "night-workspaces", "night-ai" },
            center = {
                -- Samsung: one centered group (each *-center widget is empty on the Mac).
                "night-workspaces-center",
                "night-ai-center",
                "night-stats-center",
                "night-volume-center",
                "night-wifi-center",
                "night-battery-details-center",
                "night-control-center-center",
                "night-keys-center",
                "night-clock-center",
            },
            trailing = {
                -- Mac: status widgets (empty on the Samsung).
                "night-stats",
                "night-volume",
                "night-wifi",
                "night-battery-details",
                "night-control-center",
                "night-keys",
                "night-clock",
            },

            -- Keep the inherited Mac-bar crowding order for renamed widgets.
            priority = {
                "workspaces",
                "app-menu",
                "apple-menu",
                "night-clock",
                "night-control-center",
                "omniwm",
                "hidden-bar",
                "night-battery-details",
                "night-wifi",
                "night-volume",
                "notifications",
                "scratchpads",
                "system-stats",
                "media",
                "active-window",
            },

            -- Reference the app's popouts without placing their buttons in a lane.
            -- Clicks toggle the widgets themselves, not this non-hovering drawer.
            drawer = {
                ["night-system-panels"] = {
                    widgets = { "stats", "volume", "wifi", "battery-details", "control-center", "clock" },
                },
            },

            -- Cyberpunk look: full-width dark slab over the menu bar, item
            -- chips, and neon accent highlight on the active workspace.
            workspaceBar = {
                position = "overlappingMenuBar",
                height = 32,
                fullWidth = true,
                reserveLayoutSpace = true,
                transparentBackground = true,
                backgroundOpacity = 0,
                solidBlackBackground = false,
                showItemBackgrounds = false,
                showAccentHighlights = true,
                showLabels = true,
                systemStatsButton = false,
            },
        },
    },
}
