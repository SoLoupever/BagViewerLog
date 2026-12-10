local addonName, ns = ...

-- Onglet Apparence : thème du fond et opacité (curseur en %).

local C = ns.UI.Colors

local PAD, BTN_H, GAP = 12, 26, 6
local PAGE_H = 190

local themeBtns = {}
local slider, valueText

local function MarkThemes()
    local cur = ns.Appearance.GetTheme()
    for i = 1, #themeBtns do
        local b = themeBtns[i]
        b.selected = b.themeID == cur
        local c = b.selected and C.btnHoverBorder or C.btnBorder
        b:SetBackdropBorderColor(c[1], c[2], c[3], 1)
    end
end

local function Refresh()
    MarkThemes()
    slider:SetValue(ns.Appearance.GetOpacity())
end

local function Header(page, y, labelKey, descKey)
    local label = page:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    label:SetPoint("TOPLEFT", page, "TOPLEFT", PAD, y)
    label:SetText(ns.L(labelKey))
    local desc = page:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    desc:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -2)
    desc:SetPoint("RIGHT", page, "RIGHT", -PAD, 0)
    desc:SetJustifyH("LEFT")
    desc:SetTextColor(C.textDim[1], C.textDim[2], C.textDim[3], 1)
    desc:SetText(ns.L(descKey))
    return label
end

local function BuildThemes(page)
    Header(page, -PAD, "APPEARANCE_THEME", "APPEARANCE_THEME_DESC")
    local list = ns.UI.GetThemes()
    local n = #list
    local w = (page:GetWidth() - PAD * 2 - (n - 1) * GAP) / n
    for i, def in ipairs(list) do
        local b = ns.UI.Button(page, w, BTN_H, ns.L(def.labelKey))
        b:SetPoint("TOPLEFT", page, "TOPLEFT", PAD + (i - 1) * (w + GAP), -(PAD + 38))
        b.themeID = def.id
        b:SetScript("OnLeave", function(s)
            local c = s.selected and C.btnHoverBorder or C.btnBorder
            s:SetBackdropColor(C.btnBg[1], C.btnBg[2], C.btnBg[3], C.btnBg[4])
            s:SetBackdropBorderColor(c[1], c[2], c[3], 1)
        end)
        b:SetScript("OnClick", function(s) ns.Appearance.SetTheme(s.themeID) end)
        themeBtns[i] = b
    end
end

local function BuildSlider(page)
    local label = Header(page, -(PAD + 86), "APPEARANCE_OPACITY", "APPEARANCE_OPACITY_DESC")

    valueText = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    valueText:SetPoint("TOPRIGHT", page, "TOPRIGHT", -PAD, -(PAD + 86))

    slider = ns.UI.Flat(page, "inner", "innerBorder", "Slider")
    slider:SetOrientation("HORIZONTAL")
    slider:SetHeight(14)
    slider:SetPoint("TOPLEFT", page, "TOPLEFT", PAD, -(PAD + 124))
    slider:SetPoint("TOPRIGHT", page, "TOPRIGHT", -PAD, -(PAD + 124))
    slider:SetMinMaxValues(0, 100)
    slider:SetValueStep(5)
    slider:SetObeyStepOnDrag(true)

    local thumb = slider:CreateTexture(nil, "OVERLAY")
    thumb:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 1)
    thumb:SetSize(8, 20)
    slider:SetThumbTexture(thumb)

    slider:SetScript("OnValueChanged", function(_, v, user)
        valueText:SetText(string.format(ns.L("APPEARANCE_PERCENT_FMT"), v))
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
