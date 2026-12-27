local addonName, ns = ...

-- Objets verrouillés par le joueur (Alt + clic gauche dans le sac ou la banque) :
-- exclus de la vente groupée ; clic droit bloqué chez un marchand (ui/LockGuard.lua).
-- Équipement : un exemplaire précis (GUID) ; autres objets : toutes les piles (ID).
-- Réglages : "locked" = { [GUID | itemID] = true }, "lock" = false si désactivé.
-- LOCK_CHANGED : l'état d'un objet ou l'option a changé.

local LAST_BAG = ns.VBAG_BASE - 1
local CLASSES = {
    [Enum.ItemClass.Weapon]     = true,
    [Enum.ItemClass.Armor]      = true,
    [Enum.ItemClass.Profession] = true,
}

local loc = ItemLocation:CreateEmpty()

ns.Lock = {}

local function Store()
    return ns.Settings.Table("locked")
end

local function Key(bag, slot, id, classID)
    if not CLASSES[classID] then return id end
    loc:SetBagAndSlot(bag, slot)
    return C_Item.DoesItemExist(loc) and C_Item.GetItemGUID(loc) or nil
end

function ns.Lock.IsEnabled()
    return ns.Settings.Get("lock") ~= false
end

function ns.Lock.SetEnabled(on)
    ns.Settings.Set("lock", on and true or false)
    ns.Fire("LOCK_CHANGED")
end

-- entry : objet du snapshot (id, bag, slot, classID).
function ns.Lock.Is(entry)
    local id, bag = entry.id, entry.bag
    if not id or not bag or bag < 0 or bag > LAST_BAG then return false end
    local store = Store()
    if next(store) == nil or not ns.Lock.IsEnabled() then return false end
    local key = Key(bag, entry.slot, id, entry.classID)
    return key ~= nil and store[key] == true
end

local function Toggle(bag, slot)
    local id = C_Container.GetContainerItemID(bag, slot)
    if not id then return end
    local key = Key(bag, slot, id, (select(6, C_Item.GetItemInfoInstant(id))))
    if not key then return end
    local store = Store()
    store[key] = not store[key] or nil
    ns.Fire("LOCK_CHANGED")
end

ns.On("ITEM_PRECLICK", function(bag, slot, mouse)
    if mouse ~= "LeftButton" or not IsAltKeyDown() or IsShiftKeyDown() or IsControlKeyDown() then return end
    if not ns.Lock.IsEnabled() or CursorHasItem() then return end
    -- Après le clic natif : le rendu ne change pas le bouton en cours de clic.
    C_Timer.After(0, function() Toggle(bag, slot) end)
end)
