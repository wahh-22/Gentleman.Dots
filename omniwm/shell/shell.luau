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
                "stats-center",
                "volume-center",
                "wifi-center",
                "battery-details-center",
                "control-center-center",
                "night-keys-center",
                "clock-center",
            },
            trailing = {
                -- Mac: quota and status widgets (empty on the Samsung).
                "stats",
                "volume",
                "wifi",
                "battery-details",
                "control-center",
                "night-keys",
                "clock",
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
