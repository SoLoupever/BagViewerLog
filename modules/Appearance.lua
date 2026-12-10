local addonName, ns = ...

-- Apparence : id du thème et opacité du fond (%). L'UI réagit à APPEARANCE_CHANGED.

ns.Appearance = {}

local DEFAULT_THEME, DEFAULT_OPACITY = "bagviewerlog", 100

function ns.Appearance.GetTheme()
    return ns.Settings.Get("theme") or DEFAULT_THEME
end

function ns.Appearance.SetTheme(id)
    if id == ns.Appearance.GetTheme() then return end
    ns.Settings.Set("theme", id ~= DEFAULT_THEME and id or nil)
    ns.Fire("APPEARANCE_CHANGED")
end

function ns.Appearance.GetOpacity()
    return ns.Settings.Get("opacity") or DEFAULT_OPACITY
end

function ns.Appearance.SetOpacity(pct)
    pct = math.floor(math.min(100, math.max(0, pct)) + 0.5)
    if pct == ns.Appearance.GetOpacity() then return end
    ns.Settings.Set("opacity", pct ~= DEFAULT_OPACITY and pct or nil)
    ns.Fire("APPEARANCE_CHANGED")
end
