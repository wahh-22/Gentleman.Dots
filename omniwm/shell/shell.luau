-- Gentleman profile: Night City blue with a cyberpunk neon accent.
-- The profile folder ~/.config/omniwm/shell/gentleman/ only adds the theme;
-- widgets come from OmniWM's managed default/ profile.
return {
    profile = "gentleman",
    profiles = {
        gentleman = {
            theme = "gentleman-blue",

            -- Layout modeled on the reference bar: OmniWM + workspaces on the
            -- left, nothing centered, system status on the right.
            leading = { "night-workspaces" },
            center = {
                -- Samsung: one centered group (each *-center widget is empty on the Mac).
                "night-workspaces-center",
                "stats-center",
                "volume-center",
                "wifi-center",
                "battery-details-center",
                "control-center-center",
                "clock-center",
            },
            trailing = {
                -- Mac: OmniWM's status buttons (copies that are empty on the Samsung).
                "stats",
                "volume",
                "wifi",
                "battery-details",
                "control-center",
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
