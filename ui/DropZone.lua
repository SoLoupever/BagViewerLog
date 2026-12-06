local addonName, ns = ...

-- Dépôt au curseur sur tout le cadre : l'objet va dans un emplacement libre.
-- ns.UI.DropZone.Attach(frame, getFree) ; getFree() -> liste d'emplacements libres.

local REAGENT = Enum.BagIndex and Enum.BagIndex.ReagentBag
local CONTAINER = Enum.ItemClass.Container

ns.UI.DropZone = {}

-- Un sac au curseur évite les sacs spécialisés, qui le refusent.
function ns.UI.DropZone.PickFree(free)
    local id = ns.Cursor.GetItemID()
    local classID = id and select(6, C_Item.GetItemInfoInstant(id))
    if classID == CONTAINER then
        for i = 1, #free do
            local bag = free[i].bag
            if bag ~= REAGENT and select(2, C_Container.GetContainerNumFreeSlots(bag)) == 0 then
                return free[i]
            end
        end
    end
    return free[1]
end

function ns.UI.DropZone.Attach(frame, getFree)
    local function Drop()
        if not ns.Cursor.GetItemID() then return end
        local free = getFree()
        local s = free and #free > 0 and ns.UI.DropZone.PickFree(free)
        if s and s.bag < (ns.VBAG_BASE or math.huge) then
            C_Container.PickupContainerItem(s.bag, s.slot)
        end
    end
    frame:HookScript("OnMouseUp", function(_, button)
        if button == "LeftButton" then Drop() end
    end)
    frame:HookScript("OnReceiveDrag", Drop)
end
