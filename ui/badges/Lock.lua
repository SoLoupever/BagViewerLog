local addonName, ns = ...

-- Cadenas des objets verrouillés, bord droit (les coins portent d'autres pastilles).

ns.UI.RegisterBadge({
    id = "lock", texture = "Interface\\AddOns\\BagViewerLog\\Assets\\cadenas", size = 14,
    point = "RIGHT", offsetX = -1, offsetY = 0,
    get = function(entry)
        return ns.Lock.Is(entry) or nil
    end,
})
