local addonName, ns = ...

-- Case d'un objet retiré (modules/RemovedSlots.lua) : croix, sans action.

local function OnEnter(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(ns.L("REMOVED_SLOT_TIP"))
    GameTooltip:Show()
end

ns.UI.RegisterButtonKind({
    matches = function(bag) return bag == ns.GHOST_BAG end,
    create = function(parent)
        local btn = CreateFrame("ItemButton", nil, parent)
        local cross = btn:CreateTexture(nil, "OVERLAY")
        cross:SetAtlas("communities-icon-redx")
        cross:SetPoint("TOPLEFT", 8, -8)
        cross:SetPoint("BOTTOMRIGHT", -8, 8)
        btn:SetScript("OnEnter", OnEnter)
        btn:SetScript("OnLeave", GameTooltip_Hide)
        return btn
    end,
})
