local addonName, ns = ...

-- Clic droit sur un objet du sac, banque ouverte : dépôt dans le type de banque
-- affiché (pile incomplète d'abord, sinon premier emplacement libre).
-- Passe par le curseur : indépendant du type actif côté Blizzard.

local LAST_BAG = Enum.BagIndex.ReagentBag or 5
local HOLD = 1   -- durée d'un emplacement réservé (s)

local reserved = {}   -- bag * 1000 + slot -> GetTime()

local function IsFree(s)
    local key = s.bag * 1000 + s.slot
    local t = reserved[key]
    if t and GetTime() - t < HOLD then return false end
    return C_Container.GetContainerItemInfo(s.bag, s.slot) == nil
end

local function FindTarget(snap, itemID, count)
    local max = C_Item.GetItemMaxStackSizeByID(itemID) or 1
    if max > 1 then
        for _, list in pairs(snap.slots) do
            for i = 1, #list do
                local e = list[i]
                if e.id == itemID and e.count and e.count + count <= max then
                    local info = C_Container.GetContainerItemInfo(e.bag, e.slot)
                    if info and info.itemID == itemID and info.stackCount + count <= max then
                        return e
                    end
                end
            end
        end
    end
    for i = 1, #snap.free do
        if IsFree(snap.free[i]) then return snap.free[i] end
    end
end

ns.On("ITEM_PRECLICK", function(bag, slot, mouse)
    if mouse ~= "RightButton" or IsModifiedClick() then return end
    if bag < 0 or bag > LAST_BAG or ns.Bank.IsTab(bag) then return end
    local def = ns.Bank.GetViewedType()
    if not def then return end

    local info = C_Container.GetContainerItemInfo(bag, slot)
    if not info or info.isLocked then return end
    local location = ItemLocation:CreateFromBagAndSlot(bag, slot)
    if not C_Bank.IsItemAllowedInBankType(def.bankType, location) then return end

    ClearCursor()
    local target = FindTarget(ns.Bank.Get(def.id), info.itemID, info.stackCount)
    if not target then
        UIErrorsFrame:AddExternalErrorMessage(ns.L("BANK_DEPOSIT_FULL"))
        return
    end
    reserved[target.bag * 1000 + target.slot] = GetTime()
    C_Container.PickupContainerItem(bag, slot)
    C_Container.PickupContainerItem(target.bag, target.slot)
end)
