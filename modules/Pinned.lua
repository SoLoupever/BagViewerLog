local addonName, ns = ...

-- Objets épinglés par le joueur : première section des vues par sac ("Un seul
-- sac", "Multi-sacs"). L'objet reste dans son sac, seul l'affichage change.
-- Épingler / détacher : déposer l'objet sur l'emplacement de la section.
-- Réglage "pinned" = { [itemID] = rang } : toutes les piles de l'objet, dans
-- l'ordre où elles ont été épinglées. PINNED_CHANGED : la liste a changé.

ns.Pinned = {}

local function Store()
    return ns.Settings.Table("pinned")
end

function ns.Pinned.Is(itemID)
    return Store()[itemID] ~= nil
end

function ns.Pinned.Toggle(itemID)
    local store = Store()
    if store[itemID] then
        store[itemID] = nil
    else
        local last = 0
        for _, rank in pairs(store) do last = math.max(last, rank) end
        store[itemID] = last + 1
    end
    ns.Fire("PINNED_CHANGED")
end

-- Ordre d'épinglage, puis place dans les sacs.
function ns.Pinned.Sort(list)
    local store = Store()
    table.sort(list, function(a, b)
        local ra, rb = store[a.id], store[b.id]
        if ra ~= rb then return ra < rb end
        if a.bag ~= b.bag then return a.bag < b.bag end
        return a.slot < b.slot
    end)
end

local function HoldsPinned()
    local id = ns.Cursor.GetItemID()
    return id ~= nil and ns.Pinned.Is(id)
end

-- Section partagée par les vues. Son emplacement de dépôt est toujours affiché :
-- la grille ne bouge pas quand on prend un objet pour le ranger.
ns.Pinned.SECTION = {
    id = "view_pinned", labelKey = "VIEW_PINNED", header = true, noAssign = true,
    count = function(list) return #list end,
    dropSlot = {
        symbol = function() return HoldsPinned() and "-" or "+" end,
        tip    = function() return ns.L(HoldsPinned() and "UNPIN_TIP" or "PIN_TIP") end,
        drop   = ns.Pinned.Toggle,
    },
}
