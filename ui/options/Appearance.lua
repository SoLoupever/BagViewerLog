local addonName, ns = ...

-- Onglet Apparence : cartes de thème avec aperçu, opacité du fond (curseur en %).

local C = ns.UI.Colors
local K = ns.UI.OptionsKit

local PAD, GAP = 16, 12
local CARDS_Y, CARD_H, PREVIEW_H = 64, 112, 70
local OPACITY_Y = CARDS_Y + CARD_H + 20
local PAGE_H = OPACITY_Y + 100
local CHECK = "Interface\\Buttons\\UI-CheckBox-Check"

local cards = {}
local slider, valueText, fill, sliderW

local function MarkThemes()
    local cur = ns.UI.CurrentTheme().id
    for i = 1, #cards do
        local b = cards[i]
        b.selected = b.themeID == cur
        local bg = b.selected and C.accentBg or C.inner
        local bd = b.selected and C.accent or C.innerBorder
        b:SetBackdropColor(bg[1], bg[2], bg[3], 1)
        b:SetBackdropBorderColor(bd[1], bd[2], bd[3], 1)
        b.check:SetShown(b.selected)
    end
end

local function ShowOpacity(v)
    valueText:SetText(string.format(ns.L("APPEARANCE_PERCENT_FMT"), v))
    fill:SetShown(v > 0)
    if v > 0 then fill:SetWidth((sliderW - 2) * v / 100) end
end

local function Refresh()
    MarkThemes()
    for i = 1, #cards do cards[i].paintPreview() end
    local v = ns.Appearance.GetOpacity()
    slider:SetValue(v)
    ShowOpacity(v)
end

local function Header(page, y, labelKey, descKey)
    local label = K.Heading(page, ns.L(labelKey), true)
    label:SetPoint("TOPLEFT", page, "TOPLEFT", PAD, -y)
    local desc = K.Desc(page, ns.L(descKey))
    desc:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -6)
    desc:SetPoint("RIGHT", page, "RIGHT", -PAD, 0)
    return label
end

-- Mini-fenêtre aux couleurs du thème, relues à chaque Refresh (thèmes adaptatifs).
local function BuildPreview(card, def)
    local pv = ns.UI.Flat(card, "bg", "border")
    pv:SetPoint("TOPLEFT", 8, -8)
    pv:SetPoint("TOPRIGHT", -8, -8)
    pv:SetHeight(PREVIEW_H)

    local bar = pv:CreateTexture(nil, "ARTWORK")
    bar:SetSize(90, 5)
    bar:SetPoint("TOP", 0, -10)

    local slots = {}
    for i = 0, 7 do
        local row, col = i < 5 and 0 or 1, i < 5 and i or i - 5
        local slot = pv:CreateTexture(nil, "ARTWORK")
        slot:SetSize(12, 12)
        slot:SetPoint("TOPLEFT", 12 + col * 17, -28 - row * 17)
        slots[#slots + 1] = slot
    end

    function card.paintPreview()
        local bg, bd, ac = def.bg, def.border, def.accent
        pv:SetBackdropColor(bg[1], bg[2], bg[3], 1)
        pv:SetBackdropBorderColor(bd[1], bd[2], bd[3], 1)
        bar:SetColorTexture(ac[1], ac[2], ac[3], 1)
        for i = 1, #slots do slots[i]:SetColorTexture(ac[1], ac[2], ac[3], 0.3) end
    end
end

local function BuildThemes(page)
    Header(page, 0, "APPEARANCE_THEME", "APPEARANCE_THEME_DESC")
    local list = ns.UI.GetThemes()
    local n = #list
    local w = (page:GetWidth() - PAD * 2 - (n - 1) * GAP) / n
    for i, def in ipairs(list) do
        local b = ns.UI.Flat(page, "inner", "innerBorder", "Button")
        b:SetSize(w, CARD_H)
        b:SetPoint("TOPLEFT", page, "TOPLEFT", PAD + (i - 1) * (w + GAP), -CARDS_Y)
        b.themeID = def.id
        BuildPreview(b, def)

        local name = ns.UI.Font(b:CreateFontString(nil, "OVERLAY", "GameFontNormal"))
        name:SetPoint("BOTTOMLEFT", 10, 10)
        ns.UI.Tint(name, "SetTextColor", "text")
        name:SetText(ns.L(def.labelKey))

        b.check = b:CreateTexture(nil, "OVERLAY")
        b.check:SetSize(18, 18)
        b.check:SetPoint("BOTTOMRIGHT", -8, 6)
        b.check:SetTexture(CHECK)
        ns.UI.Tint(b.check, "SetVertexColor", "accent")

        b:SetScript("OnEnter", function(s)
            if not s.selected then s:SetBackdropBorderColor(C.btnHoverBorder[1], C.btnHoverBorder[2], C.btnHoverBorder[3], 1) end
        end)
        b:SetScript("OnLeave", MarkThemes)
        b:SetScript("OnClick", function(s) ns.Appearance.SetTheme(s.themeID) end)
        cards[i] = b
    end
end

local function BuildSlider(page)
    Header(page, OPACITY_Y, "APPEARANCE_OPACITY", "APPEARANCE_OPACITY_DESC")

    valueText = ns.UI.Font(page:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"))
    valueText:SetPoint("TOPRIGHT", page, "TOPRIGHT", -PAD, -OPACITY_Y)
    ns.UI.Tint(valueText, "SetTextColor", "accentLight")

    sliderW = page:GetWidth() - PAD * 2
    slider = ns.UI.Flat(page, "inner", "innerBorder", "Slider")
    slider:SetOrientation("HORIZONTAL")
    slider:SetSize(sliderW, 10)
    slider:SetPoint("TOPLEFT", page, "TOPLEFT", PAD, -(OPACITY_Y + 66))
    slider:SetMinMaxValues(0, 100)
    slider:SetValueStep(5)
    slider:SetObeyStepOnDrag(true)

    fill = slider:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("TOPLEFT", 1, -1)
    fill:SetPoint("BOTTOMLEFT", 1, 1)
    ns.UI.Tint(fill, "SetColorTexture", "primary")

    local thumb = slider:CreateTexture(nil, "OVERLAY")
    thumb:SetColorTexture(1, 1, 1, 1)
    thumb:SetSize(10, 18)
    slider:SetThumbTexture(thumb)

    slider:SetScript("OnValueChanged", function(_, v, user)
        ShowOpacity(v)
        if user then ns.Appearance.SetOpacity(v) end
    end)
end

ns.UI.RegisterOptionsPage({
    id = "appearance", order = 3, labelKey = "OPTIONS_TAB_APPEARANCE",
    height = PAGE_H,
    build = function(page)
        BuildThemes(page)
        BuildSlider(page)
        page:SetScript("OnShow", Refresh)
        Refresh()
        ns.On("APPEARANCE_CHANGED", function()
            if page:IsVisible() then Refresh() end
        end)
    end,
})
