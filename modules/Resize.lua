local addonName, ns = ...

-- Taille choisie du sac, par profil : colonnes de la grille et hauteur max.
-- L'UI réagit à RESIZE_CHANGED.

ns.Resize = {}

local function Store()
    return ns.Settings.Table("size")
end

-- Renvoie cols, maxH (nil : automatique).
function ns.Resize.Get(id)
    local s = Store()[id]
    if type(s) ~= "table" then return nil, nil end
    return tonumber(s.cols), tonumber(s.maxH)
end

function ns.Resize.Set(id, cols, maxH)
    local oldCols, oldH = ns.Resize.Get(id)
    if oldCols == cols and oldH == maxH then return end
    Store()[id] = { cols = cols, maxH = maxH }
    ns.Fire("RESIZE_CHANGED")
end

function ns.Resize.Reset(id)
    local s = Store()
    if not s[id] then return end
    s[id] = nil
    ns.Fire("RESIZE_CHANGED")
end
