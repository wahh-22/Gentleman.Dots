-- Gentleman Blue (Night City), cyberpunk variant for OmniShell.
-- Palette: Gentleman.Dots gentleman-blue (nvim/colors/gentleman-blue.lua).
-- Neon cyan accent with blue and violet secondaries on near-black surfaces.
-- Light and dark are identical on purpose: the look does not follow macOS
-- appearance.

local night = {
    background = "#05070F",
    surface = "#070B1A",
    elevatedSurface = "#10182E",
    highestSurface = "#1C2C54",
    foreground = "#DBE9FF",
    secondaryForeground = "#9FB0D6",
    mutedForeground = "#6B7699",
    border = "#1C2C54",
    accent = "#5CE1FF",
    accentForeground = "#05070F",
    accentContainer = "#10182E",
    accentContainerForeground = "#5CE1FF",
    secondaryAccent = "#7C5CFF",
    secondaryContainer = "#1A1440",
    secondaryContainerForeground = "#C9BDFF",
    tertiaryAccent = "#347AFF",
    tertiaryContainer = "#10182E",
    tertiaryContainerForeground = "#5CE1FF",
    success = "#4DFF88",
    warning = "#FFD23D",
    error = "#FF6B7A",
    focus = "#5CE1FF",
    shadow = "#000000",
    scrim = "#05070FB3",
    badge = "#347AFF",
    red = "#FF6B7A",
    orange = "#FF9F1C",
    yellow = "#FFD23D",
    green = "#4DFF88",
    mint = "#4DFFC3",
    teal = "#2EE6D6",
    cyan = "#5CE1FF",
    blue = "#347AFF",
    indigo = "#5B6CFF",
    purple = "#7C5CFF",
    pink = "#FF5CC8",
    brown = "#B07A4A",
    gray = "#4A5578",
}

return {
    light = night,
    dark = night,
}
