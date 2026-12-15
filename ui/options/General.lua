local addonName, ns = ...

-- Onglet Général : une carte par option du registre (ui/options/Registry.lua),
-- aperçu optionnel à gauche, interrupteur à droite.

local C = ns.UI.Colors
local K = ns.UI.OptionsKit

local PAD, CARD_H, GAP, PREVIEW = 16, 84, 10, 56

local rows = {}

local function Refresh()
    local list = ns.UI.GetOptions()
    for i = 1, #list do
        if rows[i] and rows[i].toggle then rows[i].toggle:SetOn(list[i].get() == true) end
    end
end

local function CreateCard(page, def, i)
    local r = ns.UI.Flat(page, "inner", "innerBorder")
    r:SetHeight(CARD_H)
    r:SetPoint("TOPLEFT", page, "TOPLEFT", PAD, -(i - 1) * (CARD_H + GAP))
    r:SetPoint("TOPRIGHT", page, "TOPRIGHT", -PAD, -(i - 1) * (CARD_H + GAP))

    local textX = 16
    if def.preview then
        local box = ns.UI.Flat(r, "bg", "innerBorder")
        box:SetSize(PREVIEW, PREVIEW)
        box:SetPoint("LEFT", 14, 0)
        def.preview(box)
        textX = 14 + PREVIEW + 16
    end

    -- action : bouton à la place de l'interrupteur
    local right
    if def.action then
        right = K.Button(r, 110, 28, ns.L(def.actionKey), "primary")
        right:SetScript("OnClick", def.action)
    else
        right = K.Toggle(r, function()
            def.set(not def.get())
            Refresh()
        end)
        r.toggle = right
    end
    right:SetPoint("RIGHT", -18, 0)

    local label = r:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    label:SetPoint("TOPLEFT", textX, -16)
    label:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
    label:SetText(ns.L(def.labelKey))

    local desc = K.Desc(r, ns.L(def.descKey))
    desc:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -6)
    desc:SetPoint("RIGHT", right, "LEFT", -18, 0)
    return r
end

ns.UI.RegisterOptionsPage({
    id = "general", order = 1, labelKey = "OPTIONS_TAB_GENERAL",
    height = function()
        local n = #ns.UI.GetOptions()
        return n * CARD_H + (n - 1) * GAP + PAD
    end,
    build = function(page)
        local list = ns.UI.GetOptions()
        for i = 1, #list do rows[i] = CreateCard(page, list[i], i) end
        page:SetScript("OnShow", Refresh)
        Refresh()
        -- Réglage modifié ailleurs : l'interrupteur suit.
        ns.On("COMPACT_CHANGED", function()
            if page:IsVisible() then Refresh() end
        end)
    end,
})
