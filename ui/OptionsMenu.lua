local addonName, ns = ...

-- Menu Paramètres : coque à onglets. Les onglets viennent du registre
-- (ui/options/Registry.lua) et ne sont construits qu'à leur première ouverture.

local C = ns.UI.Colors

local W, PAD = 440, 12
local HEAD_H, TAB_H, TAB_GAP = 44, 26, 6
local BODY_Y = HEAD_H + TAB_H + 8

local frame
local tabs = {}
local current   -- id de l'onglet affiché (gardé à la réouverture)

local function PageHeight(def)
    local h = def.height
    return type(h) == "function" and h() or h
end

local function Mark()
    for i = 1, #tabs do
        local t = tabs[i]
        local c = t.pageID == current and C.btnHoverBorder or C.btnBorder
        t:SetBackdropBorderColor(c[1], c[2], c[3], 1)
        t.selected = t.pageID == current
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

local function CreateTab(def, i, n)
    local width = (W - PAD * 2 - (n - 1) * TAB_GAP) / n
    local b = ns.UI.Button(frame, width, TAB_H, ns.L(def.labelKey))
    b:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD + (i - 1) * (width + TAB_GAP), -HEAD_H)
    b.pageID = def.id
    b:SetScript("OnLeave", function(s)
        local c = s.selected and C.btnHoverBorder or C.btnBorder
        s:SetBackdropColor(C.btnBg[1], C.btnBg[2], C.btnBg[3], C.btnBg[4])
        s:SetBackdropBorderColor(c[1], c[2], c[3], 1)
    end)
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

    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", 0, -16)
    title:SetTextColor(C.accent[1], C.accent[2], C.accent[3], 1)
    title:SetText(ns.L("OPTIONS_TITLE"))

    local close = ns.UI.Button(frame, 26, 26, "X")
    close:SetPoint("TOPRIGHT", -PAD, -10)
    close:SetScript("OnClick", function() frame:Hide() end)

    local pages = ns.UI.GetOptionsPages()
    for i, def in ipairs(pages) do tabs[i] = CreateTab(def, i, #pages) end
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

ns.On("FRAME_HIDDEN", function()
    if frame then frame:Hide() end
end)
