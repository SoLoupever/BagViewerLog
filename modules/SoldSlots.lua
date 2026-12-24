local addonName, ns = ...

-- Vente au marchand : l'objet vendu laisse une case "X" à sa place jusqu'à la
-- fermeture du sac (vue catégories).

ns.GHOST_BAG = -100   -- conteneur virtuel des cases vendues
local GHOST_BAG = ns.GHOST_BAG

local merchant, active, started = false, false, false
local last = {}       -- catégorie -> cases affichées au rendu précédent
local nGhost = 0
local hadFree, hadReagent

local function Key(e)
    return e.bag * 1000 + e.slot
end

local function Reset()
    wipe(last)
    started, nGhost = false, 0
    local snap = ns.Inventory.Get()
    snap.hideFree, snap.hideReagent = nil, nil
end

local function Start(snap)
    if started then return end
    started = true
    hadFree, hadReagent = #snap.free > 0, #snap.freeReagent > 0
end

local function Capture(groups)
    wipe(last)
    for cat, list in pairs(groups) do
        local recs = {}
        for i = 1, #list do
            local e = list[i]
            -- Copie : les entrées du snapshot sont réutilisées.
            recs[i] = e.bag == GHOST_BAG and e
                or { bag = e.bag, slot = e.slot, id = e.id, link = e.link, count = e.count or 1 }
        end
        last[cat] = recs
    end
end

local function Sum(lists)
    local t = {}
    for _, list in pairs(lists) do
        for i = 1, #list do
            local e = list[i]
            if e.id then t[e.id] = (t[e.id] or 0) + (e.count or 1) end
        end
    end
    return t
end

local function Restore(groups)
    local before, after = Sum(last), Sum(groups)
    local at, out = {}, {}

    for cat, recs in pairs(last) do
        local list = groups[cat]
        if not list then
            list = {}
            groups[cat] = list
        end
        wipe(at)
        wipe(out)
        for i = 1, #list do at[Key(list[i])] = list[i] end

        for i = 1, #recs do
            local r = recs[i]
            if r.bag == GHOST_BAG then
                out[i] = r
            else
                local e = at[Key(r)]
                if e and e.id == r.id then
                    out[i], at[Key(r)] = e, nil
                end
            end
        end

        for i = 1, #recs do
            if not out[i] then
                local r = recs[i]
                -- Copie restante du même objet (pile fusionnée ou déplacée).
                for j = 1, #list do
                    local e = list[j]
                    if r.link and e.link == r.link and at[Key(e)] then
                        out[i], at[Key(e)] = e, nil
                        break
                    end
                end
                if not out[i] and (after[r.id] or 0) < before[r.id] then
                    nGhost = nGhost + 1
                    out[i] = { bag = GHOST_BAG, slot = nGhost }
                end
            end
        end

        local extra = {}
        for i = 1, #list do
            if at[Key(list[i])] then extra[#extra + 1] = list[i] end
        end
        wipe(list)
        for i = 1, #recs do
            if out[i] then list[#list + 1] = out[i] end
        end
        for i = 1, #extra do list[#list + 1] = extra[i] end
    end
end

ns.On("INVENTORY_GROUPED", function(groups)
    if ns.View.GetCurrentID() ~= "category" then return Reset() end
    if not (merchant or nGhost > 0) then return end
    local snap = ns.Inventory.Get()
    if started then Restore(groups) else Start(snap) end
    Capture(groups)
    -- Pas de bloc "Vide" apparu à cause d'une vente : la fenêtre ne bouge pas.
    snap.hideFree    = nGhost > 0 and not hadFree
    snap.hideReagent = nGhost > 0 and not hadReagent
end)

ns.On("INVENTORY_ACTIVE", function(on)
    active = on
    Reset()
end)

local frame = CreateFrame("Frame")
frame:RegisterEvent("MERCHANT_SHOW")
frame:RegisterEvent("MERCHANT_CLOSED")
frame:SetScript("OnEvent", function(_, event)
    merchant = event == "MERCHANT_SHOW"
    if merchant and active and ns.View.GetCurrentID() == "category" then
        local snap = ns.Inventory.Get()
        if nGhost == 0 then started = false end
        Start(snap)
        Capture(snap.groups)
    end
end)
