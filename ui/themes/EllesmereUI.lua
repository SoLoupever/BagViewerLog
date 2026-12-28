local addonName, ns = ...

-- Thème EllesmereUI : reprend le style des sacs d'EllesmereUI (fond texturé,
-- liseré gris 1 px, bandeau sombre, titres blancs, boutons gris, barre fine
-- blanche) avec l'accent, le fond et la police lus par son API d'habillage
-- (SKINNING_API.md), suivis en direct. Aucun cadre n'est confié à l'API.

local EUI = _G.EllesmereUI
if not (EUI and EUI.RegisterSkin) then return end

local S   -- fourni à la connexion, si l'habillage de BagViewerLog y est activé

local TEXTURED = {
    bgFile   = "Interface\\AddOns\\EllesmereUI\\media\\modern_blizz.png",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    edgeSize = 1,
}

local function Gray(v, a) return { v, v, v, a or 1 } end

local STYLE_COLORS = {
    heading = Gray(1), gold = Gray(1), textDim = Gray(0.6), count = Gray(0.6),
    inner = Gray(0.03), innerBorder = Gray(0.2), accentDim = Gray(0.2),
    btnBg = Gray(0.15), btnBorder = Gray(0.25), btnText = Gray(1), btnHoverBg = Gray(0.2),
}

local SCROLLBAR = {
    track = { 1, 1, 1, 0.06 }, thumb = { 1, 1, 1, 0.25 },
    hover = { 1, 1, 1, 0.45 }, down  = { 1, 1, 1, 0.60 },
}

local Update = ns.UI.RegisterHostTheme({
    id = "ellesmereui", order = 4, labelKey = "THEME_ELLESMEREUI",
    read = function()
        if not S or (S.IsEnabled and not S.IsEnabled()) then return end
        local ar, ag, ab = S.GetAccentColor()
        -- "eui" : fond texturé ; "modern" : couleur unie choisie par le joueur.
        local textured = not (S.GetStyle and S.GetStyle() == "modern")
        local r, g, b = 0.067, 0.067, 0.067
        if not textured then
            local pr, pg, pb = S.GetPanelColor()
            if pr then r, g, b = pr, pg, pb end
        end
        local path, flag
        if S.GetFont then path, flag = S.GetFont() end
        return { r, g, b }, { 0.1, 0.1, 0.1 }, { ar, ag, ab }, {
            key = (textured and "tex:" or "uni:") .. (path or "") .. (flag or ""),
            colors = STYLE_COLORS, scrollbar = SCROLLBAR,
            backdrop = textured and TEXTURED or nil,
            tint = textured and { 0.75, 0.75, 0.75 } or nil,   -- voile noir à 25 %
            font = path and { path = path, flag = flag or "" } or nil,
            header = true, flatClose = true,
        }
    end,
})

EUI.RegisterSkin("BagViewerLog", function(skin)
    S = skin
    if S.OnLooksChanged then S.OnLooksChanged(function() Update() end) end
    Update()
end)
