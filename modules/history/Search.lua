local addonName, ns = ...

-- Recherche de l'historique : sacs et banque de tous les personnages, puis vues
-- communes (bataillon). Même syntaxe que le sac ; un mot qui est le début d'un nom
-- de personnage limite la recherche à ses objets.
-- Résultat affiché comme une vue de CategoryGrid : un en-tête par personnage, un
-- bloc par conteneur ; les piles identiques d'un bloc sont réunies.
-- HISTORY_SEARCH_CHANGED : le résultat est à relire.

local MAX_RESULTS = 600
local MIN_OWNER = 3        -- lettres minimum pour reconnaître un personnage
local DELAY = 0.2          -- attente après la dernière frappe (s)
local BAG = ns.HBAG_BASE + 900   -- conteneur virtuel des résultats

local terms = {}
local stale, serial = false, 0
local snap = { groups = {}, free = {}, count = 0, limited = false }
local tops, kids = {}, {}
local seen, skip = {}, {}
local requested, waiting = {}, false   -- noms demandés au client

ns.HistorySearch = {}

local function Queue(delay)
    serial = serial + 1
    local s = serial
    C_Timer.After(delay, function()
        if s ~= serial then return end
        stale = true
        ns.Fire("HISTORY_SEARCH_CHANGED")
    end)
end

local loader = CreateFrame("Frame")
loader:SetScript("OnEvent", function(_, _, id)
    if requested[id] == true then
        requested[id] = false   -- répondu : plus redemandé
        Queue(DELAY)
    end
end)

local function Listen(on)
    if on == waiting then return end
    waiting = on
    if on then loader:RegisterEvent("ITEM_DATA_LOAD_RESULT")
    else loader:UnregisterEvent("ITEM_DATA_LOAD_RESULT") end
end

-- Entrée sans lien dont le client ignore le nom : on le demande une fois.
local function RequestName(e)
    if e.link or requested[e.id] ~= nil or C_Item.GetItemNameByID(e.id) then return end
    requested[e.id] = true
    Listen(true)
    C_Item.RequestLoadItemDataByID(e.id)
end

-- Ajoute à list les objets de data qui correspondent. L'emplacement libre suivant
-- sert de brouillon : il n'est gardé que si l'objet est retenu.
local function Collect(data, list)
    wipe(seen)
    for bagID, slots in pairs(data) do
        if type(bagID) == "number" and type(slots) == "table" then
            for slot, e in pairs(slots) do
                if type(e) == "number" then e = { id = e, count = 1 } end
                if type(slot) == "number" and type(e) == "table" and e.id then
                    local x = ns.FillSlot(BAG, snap.count + 1, e)
                    x.count = e.count or 1
                    RequestName(x)
                    if ns.Search.Test(terms, x, skip) then
                        local key = x.link or x.id
                        local first = seen[key]
                        if first then
                            first.count = first.count + x.count
                        elseif snap.count >= MAX_RESULTS then
                            snap.limited = true
                        else
                            seen[key] = x
                            list[#list + 1] = x
                            snap.count = snap.count + 1
                        end
                    end
                end
            end
        end
    end
    table.sort(list, function(a, b)
        if a.id ~= b.id then return a.id < b.id end
        return a.slot < b.slot
    end)
end

-- Termes satisfaits par le nom du personnage.
local function MatchOwner(name)
    wipe(skip)
    if not name then return end
    name = ns.Search.Fold(name)
    for i = 1, #terms do
        local word = terms[i].word
        if word and not terms[i].neg and #word >= MIN_OWNER and name:sub(1, #word) == word then
            skip[i] = true
        end
    end
end

local function AddBlock(topID, view, data, blocks)
    if not data then return end
    local list = {}
    Collect(data, list)
    if #list == 0 then return end
    local id = topID .. ":" .. view.id
    snap.groups[id] = list
    blocks[#blocks + 1] = { id = id, labelKey = view.labelKey, noAssign = true, noBulk = true }
end

local function AddTop(id, label, blocks)
    if #blocks == 0 then return end
    tops[#tops + 1] = { id = id, label = label, header = true, noAssign = true, noBulk = true }
    kids[id] = blocks
end

local function Build()
    stale = false
    wipe(snap.groups)
    wipe(tops)
    wipe(kids)
    snap.count, snap.limited = 0, false
    if #terms == 0 then return end

    local views = ns.History.GetViews()
    for _, c in ipairs(ns.History.GetChars()) do
        local id, blocks = "search:" .. c.name .. "-" .. c.realm, {}
        MatchOwner(c.name)
        for _, view in ipairs(views) do
            if not view.shared then AddBlock(id, view, view.getData(c.name, c.realm), blocks) end
        end
        local color = RAID_CLASS_COLORS[c.class]
        local name = color and color:WrapTextInColorCode(c.name) or c.name
        AddTop(id, name .. " - " .. c.realm, blocks)
    end

    MatchOwner(nil)
    for _, view in ipairs(views) do
        if view.shared then
            local id, list = "search:" .. view.id, {}
            local data = view.getData()
            if data then Collect(data, list) end
            if #list > 0 then
                snap.groups[id] = list
                tops[#tops + 1] = { id = id, labelKey = view.labelKey, header = true,
                                    noAssign = true, noBulk = true }
            end
        end
    end
end

local NONE = {}
local view = {
    id = "historysearch", noFree = true, stack = false, bulk = false,
    tops     = function() return tops end,
    children = function(id) return kids[id] or NONE end,
    groups   = function(s) return s.groups end,
}

function ns.HistorySearch.IsActive()
    return #terms > 0
end

-- Texte vide : retour immédiat à la vue normale, tout est libéré.
function ns.HistorySearch.Set(text)
    local was = #terms > 0
    terms = ns.Search.Parse(text)
    if #terms > 0 then
        Queue(DELAY)
        return
    end
    serial = serial + 1   -- annule la recherche en attente
    Build()
    ns.DropSlots(BAG)
    wipe(requested)
    Listen(false)
    if was then ns.Fire("HISTORY_SEARCH_CHANGED") end
end

-- Renvoie le snapshot ({ groups, count, limited }) et sa vue.
function ns.HistorySearch.Get()
    if stale then Build() end
    return snap, view
end

-- Le classement change : le critère c: est à relire.
for _, ev in ipairs({ "ASSIGN_CHANGED", "CATEGORIES_CHANGED" }) do
    ns.On(ev, function() stale = true end)
end
