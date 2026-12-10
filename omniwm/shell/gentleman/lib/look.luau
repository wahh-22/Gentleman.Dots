-- gentleman profile look: OmniWM's bundled skin restyled as a Night City HUD.
-- A lib file in a profile replaces OmniWM's file of the same name, so every
-- widget (copied or default) that requires "../lib/look" uses this one.
--   * all text in Kode Mono (bundled in gentleman/fonts/)
--   * secondary text and bar icons in blue #347AFF (tertiaryAccent)
--   * cyan hover highlight
-- Kept from OmniWM's default look.luau: capsules and the glass palette panel.

local FONT = "Kode Mono"
local BLUE = "tertiaryAccent"

return require("./skin")({
    capsules = true,
    hover = "accent/0.12",
    text = function(props)
        if props.color == nil and props.role == "secondary" then
            props.color = BLUE
        end
        props.role = nil
        props.font = props.font or FONT
        return ui.text(props)
    end,
    barGlyph = function(ctx, props)
        if not ctx.data.bar.style.vertical then
            props.size = 15 * (ctx.data.bar.style.height / 32)
            props.weight = "semibold"
        end
        props.color = props.color or BLUE
        return ui.symbol(props)
    end,
    commandPalettePanel = function(_, props)
        props.radius = 28
        props.material = "glass"
        props.center = false
        return ui.column(props)
    end,
})
