local addonName, ns = ...

-- Onglet Général : une case par option du registre (ui/options/Registry.lua).

local C = ns.UI.Colors

local PAD, ROW_H, BOX = 12, 50, 18

local rows = {}

local function Refresh()
    local list = ns.UI.GetOptions()
    for i = 1, #list do
        if rows[i] then rows[i].check:SetShown(list[i].get() == true) end
    end
end

local function CreateRow(page, def, i)
    local r = CreateFrame("Button", nil, page)
    r:SetHeight(ROW_H)
    r:SetPoint("TOPLEFT", page, "TOPLEFT", PAD, -(i - 1) * ROW_H)
    r:SetPoint("TOPRIGHT", page, "TOPRIGHT", -PAD, -(i - 1) * ROW_H)

    local box = ns.UI.Flat(r, "inner", "innerBorder")
    box:SetSize(BOX, BOX)
    box:SetPoint("TOPLEFT", 0, -4)

    r.check = box:CreateTexture(nil, "ARTWORK")
    r.check:SetPoint("TOPLEFT", 3, -3)
    r.check:SetPoint("BOTTOMRIGHT", -3, 3)
    r.check:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 1)

    local label = r:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    label:SetPoint("TOPLEFT", box, "TOPRIGHT", 8, -2)
    label:SetText(ns.L(def.labelKey))

    local desc = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    desc:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -2)
    desc:SetPoint("RIGHT", r, "RIGHT", 0, 0)
    desc:SetJustifyH("LEFT")
    desc:SetTextColor(C.textDim[1], C.textDim[2], C.textDim[3], 1)
    desc:SetText(ns.L(def.descKey))

    r:SetScript("OnClick", function()
        def.set(not def.get())
        Refresh()
    end)
    r:SetScript("OnEnter", function() box:SetBackdropBorderColor(C.accent[1], C.accent[2], C.accent[3], 1) end)
    r:SetScript("OnLeave", function() box:SetBackdropBorderColor(C.innerBorder[1], C.innerBorder[2], C.innerBorder[3], 1) end)
    return r
end

ns.UI.RegisterOptionsPage({
    id = "general", order = 1, labelKey = "OPTIONS_TAB_GENERAL",
    height = function() return #ns.UI.GetOptions() * ROW_H + PAD end,
    build = function(page)
        local list = ns.UI.GetOptions()
        for i = 1, #list do rows[i] = CreateRow(page, list[i], i) end
        page:SetScript("OnShow", Refresh)
        Refresh()
        -- Réglage modifié ailleurs : la case suit.
        ns.On("COMPACT_CHANGED", function()
            if page:IsVisible() then Refresh() end
        end)
    end,
})
