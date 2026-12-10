local addonName, ns = ...

-- Clé mythique+ : détection, niveau et catégorie dédiée.

local IsItemKeystoneByID = C_Item.IsItemKeystoneByID

local isKey = {}   -- itemID -> bool

ns.Keystone = {}

function ns.Keystone.IsKeystone(entry)
    local id = entry.id
    if not id then return false end
    local v = isKey[id]
    if v == nil then
        v = IsItemKeystoneByID(id)
        isKey[id] = v
    end
    return v
end

local LAST_BAG = Enum.BagIndex.ReagentBag
local GetContainerItemLink = C_Container.GetContainerItemLink

local seenBag, seenSlot, seenLevel   -- dernière clé affichée

local function LevelFromLink(link)
    local level = link and link:match("keystone:[^:]*:[^:]*:(%d+)")
    return level and tonumber(level)
end

-- Niveau lu sur le lien en direct de l'emplacement, sinon sur celui de l'entrée.
function ns.Keystone.GetLevel(entry)
    if not ns.Keystone.IsKeystone(entry) then return nil end
    local bag, slot = entry.bag, entry.slot
    local link = bag and slot and bag <= LAST_BAG and GetContainerItemLink(bag, slot)
    local level = LevelFromLink(link or entry.link)
    if link then seenBag, seenSlot, seenLevel = bag, slot, level end
    return level
end

-- Le niveau change sans vider l'emplacement : relance un rendu.
local queued = false
local function QueueRefresh()
    if queued then return end
    queued = true
    C_Timer.After(0.3, function()
        queued = false
        ns.Fire("CATEGORIES_CHANGED")
    end)
end

local function HasKeystone(link)
    return link and link:find("keystone:", 1, true)
end

local function LinkChanged()
    return seenBag and LevelFromLink(GetContainerItemLink(seenBag, seenSlot)) ~= seenLevel
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ITEM_CHANGED")
frame:RegisterEvent("BAG_UPDATE_DELAYED")
frame:RegisterEvent("CHALLENGE_MODE_COMPLETED")
frame:RegisterEvent("CHALLENGE_MODE_RESET")
frame:SetScript("OnEvent", function(_, event, prevLink, newLink)
    if event == "ITEM_CHANGED" then
        if not (HasKeystone(newLink) or HasKeystone(prevLink)) then return end
    elseif event == "BAG_UPDATE_DELAYED" then
        if not LinkChanged() then return end
    end
    QueueRefresh()
end)

-- Sac ouvert : le lien peut changer sans événement (PNJ), d'où un contrôle léger.
local ticker
ns.On("INVENTORY_ACTIVE", function(on)
    if ticker then
        ticker:Cancel()
        ticker = nil
    end
    if not on then
        seenBag, seenSlot, seenLevel = nil, nil, nil
        return
    end
    ticker = C_Timer.NewTicker(0.5, function()
        if LinkChanged() then QueueRefresh() end
    end)
end)

ns.RegisterCategory({
    id = "keystone", labelKey = "CAT_KEYSTONE", order = 5, priority = 5,
    match = ns.Keystone.IsKeystone,
})
