local addonName, ns = ...

-- Croix d'effacement de la recherche, visible seulement si du texte est saisi.

ns.On("SEARCHBOX_CREATED", function(box)
    local btn = CreateFrame("Button", nil, box)
    btn:SetSize(16, 16)
    btn:SetPoint("RIGHT", -6, 0)
    btn:Hide()
    box:SetTextInsets(8, 26, 0, 0)

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    icon:SetAtlas("common-search-clearbutton")
    icon:SetAlpha(0.6)

    btn:SetScript("OnEnter", function(self)
        icon:SetAlpha(1)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(ns.L("SEARCH_CLEAR"))
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function()
        icon:SetAlpha(0.6)
        GameTooltip:Hide()
    end)
    btn:SetScript("OnClick", function() box:SetText("") end)

    box:HookScript("OnTextChanged", function(s)
        btn:SetShown(s:GetText() ~= "")
    end)
end)
