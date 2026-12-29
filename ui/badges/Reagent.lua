local addonName, ns = ...

-- Feuille des composants, coin haut-droit.

ns.UI.RegisterBadge({
    id = "reagent", texture = "Interface\\AddOns\\BagViewerLog\\Assets\\composants", size = 14,
    point = "TOPRIGHT", offsetX = -2, offsetY = -2,
    get = function(entry)
        return ns.Reagent.Is(entry) or nil
    end,
})
