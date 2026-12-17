local addonName, ns = ...

-- Fond des fenêtres : registre de thèmes + application du thème et de l'opacité.
-- def = { id, order, labelKey, backdrop = table SetBackdrop,
--         bg = {r,g,b}, border = {r,g,b}, accent = {r,g,b} (aperçu du menu),
--         scrollbar = { track, thumb, hover, down = {r,g,b,a} } }.

local themes, sorted = {}, nil
local panels = {}

function ns.UI.RegisterTheme(def)
    themes[def.id] = def
    sorted = nil
end

function ns.UI.GetThemes()
    if not sorted then
        sorted = {}
        for _, d in pairs(themes) do sorted[#sorted + 1] = d end
        table.sort(sorted, function(a, b) return a.order < b.order end)
    end
    return sorted
end

local function Current()
    return themes[ns.Appearance.GetTheme()] or themes["bagviewerlog"]
end

local function Apply(f, t, alpha)
    if f.bvlTheme ~= t.id then
        f.bvlTheme = t.id
        f:SetBackdrop(t.backdrop)
        f:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 1)
    end
    f:SetBackdropColor(t.bg[1], t.bg[2], t.bg[3], alpha)
end

ns.UI.CurrentTheme = Current

-- frame : cadre créé avec BackdropTemplate (ns.UI.Flat).
function ns.UI.Surface(frame)
    panels[#panels + 1] = frame
    Apply(frame, Current(), ns.Appearance.GetOpacity() / 100)
end

ns.On("APPEARANCE_CHANGED", function()
    local t, alpha = Current(), ns.Appearance.GetOpacity() / 100
    for i = 1, #panels do Apply(panels[i], t, alpha) end
end)
