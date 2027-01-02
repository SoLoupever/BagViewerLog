local addonName, ns = ...

-- Emplacement "+" : déposer l'objet tenu au curseur classe cet objet dans la
-- catégorie du "+" (l'objet retourne dans son sac, rien n'est déplacé).
-- Un bloc peut fournir le sien : def.dropSlot = { symbol() -> texte du bouton,
-- tip() -> infobulle, drop(itemID) }.
-- Une instance par cadre (sac, banque) : ns.UI.NewPlusSlots().

local C = ns.UI.Colors

local function Drop(self)
    local itemID = ns.Cursor.GetItemID()
    if not itemID then return end
    if self.custom then
        self.custom.drop(itemID)
    else
        ns.Assign.Set(itemID, self.catID)
    end
    ClearCursor()
end

local function Create(parent, size)
    local b = ns.UI.Flat(parent, "inner", "innerBorder", "Button")
    b:SetSize(size, size)
    b:RegisterForClicks("LeftButtonUp")

    local plus = ns.UI.Font(b:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge"))
    plus:SetPoint("CENTER", 0, 1)
    b.plus = plus
    ns.UI.Tint(plus, "SetTextColor", "accent")

    b:SetScript("OnClick", Drop)
    b:SetScript("OnReceiveDrag", Drop)
    b:SetScript("OnEnter", function(s)
        s:SetBackdropBorderColor(C.accent[1], C.accent[2], C.accent[3], 1)
        GameTooltip:SetOwner(s, "ANCHOR_TOP")
        GameTooltip:AddLine(s.custom and s.custom.tip() or ns.L("PLUS_TIP"), 1, 1, 1, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function(s)
        s:SetBackdropBorderColor(C.innerBorder[1], C.innerBorder[2], C.innerBorder[3], 1)
        GameTooltip_Hide()
    end)
    return b
end

function ns.UI.NewPlusSlots()
    local P = {}
    local pool, used = {}, 0
    local size = 37

    function P.SetSize(s)
        if s == size then return end
        size = s
        for i = 1, #pool do pool[i]:SetSize(s, s) end
    end

    function P.Reset()
        for i = 1, used do pool[i]:Hide() end
        used = 0
    end

    -- custom : def.dropSlot du bloc (optionnel).
    function P.Acquire(parent, catID, custom)
        used = used + 1
        local b = pool[used]
        if not b then
            b = Create(parent, size)
            pool[used] = b
        end
        b.catID, b.custom = catID, custom
        b.plus:SetText(custom and custom.symbol() or "+")
        b:Show()
        return b
    end

    return P
end
