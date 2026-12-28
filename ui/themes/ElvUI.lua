local addonName, ns = ...

-- Thème ElvUI : fond, bordure et couleur de valeur lus dans E.media, puis suivis
-- en direct quand ils changent dans les options d'ElvUI.

local E = _G.ElvUI and _G.ElvUI[1]
if not E then return end

-- Couleur d'ElvUI : { r, g, b } en indices ou en champs.
local function RGB(c)
    return c and { c[1] or c.r, c[2] or c.g, c[3] or c.b }
end

local Update = ns.UI.RegisterHostTheme({
    id = "elvui", order = 3, labelKey = "THEME_ELVUI",
    read = function()
        local m = E.media
        if not m then return end
        return RGB(m.backdropfadecolor or m.backdropcolor), RGB(m.bordercolor), RGB(m.rgbvaluecolor)
    end,
})

if E.UpdateMedia then hooksecurefunc(E, "UpdateMedia", function() Update() end) end
