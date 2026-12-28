local addonName, ns = ...

-- Menu Paramètres : coque à onglets. Les onglets viennent du registre
-- (ui/options/Registry.lua) et ne sont construits qu'à leur première ouverture.

local C = ns.UI.Colors

local W, PAD = 640, 16
local HEAD_H, TAB_H, TAB_GAP, BAR_PAD = 48, 28, 4, 4
local BAR_Y = HEAD_H + 10
local BODY_Y = BAR_Y + TAB_H + BAR_PAD * 2 + 14

local frame
local tabs = {}
local current   -- id de l'onglet affiché (gardé à la réouverture)

local function PageHeight(def)
    local h = def.height
    return type(h) == "function" and h() or h
end

local function PaintTab(t, hover)
    local sel = t.selected
    local bg = sel and C.accentBg or C.inner
    local bd = sel and C.accent or (hover and C.innerBorder or C.inner)
    local tc = (sel or hover) and C.text or C.textDim
    t:SetBackdropColor(bg[1], bg[2], bg[3], 1)
    t:SetBackdropBorderColor(bd[1], bd[2], bd[3], 1)
    t.label:SetTextColor(tc[1], tc[2], tc[3], 1)
end

local function Mark()
    for i = 1, #tabs do
        tabs[i].selected = tabs[i].pageID == current
        PaintTab(tabs[i], false)
    end
end

local function Select(id)
    current = id
    for i, def in ipairs(ns.UI.GetOptionsPages()) do
        local t = tabs[i]
        if def.id == id then
            local h = PageHeight(def)
            frame:SetSize(W, BODY_Y + h)
            if not t.page then
                t.page = CreateFrame("Frame", nil, frame)
                t.page:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -BODY_Y)
                t.page:SetSize(W, h)
                def.build(t.page)
            end
            t.page:SetSize(W, h)
            t.page:Show()
        elseif t.page then
            t.page:Hide()
        end
    end
    Mark()
end

local function CreateTab(bar, def, i, n)
    local width = (W - PAD * 2 - BAR_PAD * 2 - (n - 1) * TAB_GAP) / n
    local b = ns.UI.Button(bar, width, TAB_H, ns.L(def.labelKey))
    b:SetPoint("TOPLEFT", bar, "TOPLEFT", BAR_PAD + (i - 1) * (width + TAB_GAP), -BAR_PAD)
    b.pageID = def.id
    b:SetScript("OnEnter", function(s) PaintTab(s, true) end)
    b:SetScript("OnLeave", function(s) PaintTab(s, false) end)
    b:SetScript("OnClick", function(s) Select(s.pageID) end)
    return b
end

local function Build()
    frame = ns.UI.Flat(UIParent, "bg", "border")
    frame:SetFrameStrata("DIALOG")
    frame:EnableMouse(true)
    frame:Hide()
    _G["BagViewerLogOptions"] = frame
    table.insert(UISpecialFrames, "BagViewerLogOptions")

    local title = ns.UI.Font(frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"))
    title:SetPoint("TOP", 0, -15)
    ns.UI.Tint(title, "SetTextColor", "text")
    title:SetText(ns.L("OPTIONS_TITLE"))

    local close = ns.UI.Button(frame, 28, 28, "X")
    close:SetPoint("TOPRIGHT", -PAD, -10)
    close:SetScript("OnClick", function() frame:Hide() end)

    local sep = frame:CreateTexture(nil, "ARTWORK")
    sep:SetHeight(1)
    sep:SetPoint("TOPLEFT", 0, -HEAD_H)
    sep:SetPoint("TOPRIGHT", 0, -HEAD_H)
    ns.UI.Tint(sep, "SetColorTexture", "innerBorder")

    local pages = ns.UI.GetOptionsPages()
    local bar = ns.UI.Flat(frame, "inner", "innerBorder")
    bar:SetPoint("TOPLEFT", PAD, -BAR_Y)
    bar:SetPoint("TOPRIGHT", -PAD, -BAR_Y)
    bar:SetHeight(TAB_H + BAR_PAD * 2)
    for i, def in ipairs(pages) do tabs[i] = CreateTab(bar, def, i, #pages) end
    current = current or pages[1].id

    frame:SetScript("OnShow", function(s)
        local bag = ns.UI.Frame.GetFrame()
        s:ClearAllPoints()
        if bag then s:SetPoint("TOPRIGHT", bag, "TOPLEFT", -8, -60)
        else s:SetPoint("CENTER") end
        Select(current)
    end)
end

-- pageID (optionnel) : ouvre directement cet onglet.
ns.On("OPTIONS_TOGGLE", function(pageID)
    if not frame then Build() end
    if frame:IsShown() and (not pageID or pageID == current) then
        frame:Hide()
        return
    end
    if pageID then current = pageID end
    if frame:IsShown() then Select(current) else frame:Show() end
end)

ns.On("APPEARANCE_CHANGED", function()
    if frame then Mark() end
end)

ns.On("FRAME_HIDDEN", function()
    if frame then frame:Hide() end
end)
