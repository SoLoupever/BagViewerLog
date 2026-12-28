local addonName, ns = ...

-- Fond des fenêtres : registre de thèmes + application du thème et de l'opacité.
-- def = { id, order, labelKey, backdrop = table SetBackdrop,
--         bg = {r,g,b}, border = {r,g,b}, accent = {r,g,b} (aperçu du menu),
--         scrollbar = { track, thumb, hover, down = {r,g,b,a} } }.
-- Thème adaptatif (ui/HostTheme.lua), en plus : colors = palette de remplacement,
-- font = { path, flag }, tint = couleur du fond si la texture n'est pas unie,
-- header = bandeau sombre en haut, flatClose = croix plate,
-- key = change à chaque nouvelle lecture des couleurs, available = false si
-- l'interface hôte est absente.

local themes, sorted = {}, nil
local panels = {}

function ns.UI.RegisterTheme(def)
    def.key = def.key or def.id
    themes[def.id] = def
    sorted = nil
end

function ns.UI.GetThemes()
    if not sorted then
        sorted = {}
        for _, d in pairs(themes) do
            if d.available ~= false then sorted[#sorted + 1] = d end
        end
        table.sort(sorted, function(a, b) return a.order < b.order end)
    end
    return sorted
end

-- Un thème adaptatif sans son interface laisse la place au thème par défaut ;
-- le choix reste enregistré.
local function Current()
    local t = themes[ns.Appearance.GetTheme()]
    return t and t.available ~= false and t or themes["bagviewerlog"]
end

-- Un thème adaptatif a changé de couleurs ou de disponibilité.
function ns.UI.ThemeUpdated()
    sorted = nil
    ns.Fire("APPEARANCE_CHANGED")
end

local function Apply(f, t, alpha)
    if f.bvlTheme ~= t.key then
        f.bvlTheme = t.key
        f:SetBackdrop(t.backdrop)
        f:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 1)
    end
    local c = t.tint or t.bg
    f:SetBackdropColor(c[1], c[2], c[3], alpha)

    local band = f.bvlBand
    if t.header and not f.bvlNoHeader then
        if not band then
            band = f:CreateTexture(nil, "BORDER")
            band:SetPoint("TOPLEFT", 1, -1)
            band:SetPoint("TOPRIGHT", -1, -1)
            f.bvlBand = band
        end
        band:SetHeight(f.bvlHeaderH or 40)
        band:SetColorTexture(0, 0, 0, 0.5 * alpha)
        band:Show()
    elseif band then
        band:Hide()
    end
end

ns.UI.CurrentTheme = Current

-- frame : cadre créé avec BackdropTemplate (ns.UI.Flat).
function ns.UI.Surface(frame)
    panels[#panels + 1] = frame
    ns.UI.RefreshSurface(frame)
end

function ns.UI.RefreshSurface(frame)
    Apply(frame, Current(), ns.Appearance.GetOpacity() / 100)
end

ns.On("APPEARANCE_CHANGED", function()
    local t, alpha = Current(), ns.Appearance.GetOpacity() / 100
    for i = 1, #panels do Apply(panels[i], t, alpha) end
end)
