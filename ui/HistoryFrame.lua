local addonName, ns = ...

-- Fenêtre « Historique » : sacs, banque et bataillon lus dans les données de
-- ViewerLog (lecture seule). Vues et snapshots viennent de ns.History.
-- Champ de recherche : tous les personnages à la fois (ns.HistorySearch). Elle
-- s'ouvre par HISTORY_OPEN(vue) / HISTORY_TOGGLE(vue), sans connaître les boutons.

local C  = ns.UI.Colors
local IB = ns.UI.NewItemButtons()

local COLS, SLOT, GAP, PAD = 20, 37, 4, 12
local SCROLLBAR_W = 24
local TOP_CHROME, BOTTOM_CHROME = 80, 24

local CONTENT_W = COLS * SLOT + (COLS - 1) * GAP
local FRAME_W   = PAD * 2 + CONTENT_W + SCROLLBAR_W

local frame, content, scroll, emptyText, title, charBtn, searchBox, Grid
local viewBtns = {}
local curView = "bags"

local function Highlight(btn, on)
    local c = on and C.btnHoverBorder or C.btnBorder
    btn:SetBackdropBorderColor(c[1], c[2], c[3], 1)
    btn.selected = on
end

local function CharLabel()
    local name = ns.History.GetChar()
    local data = ns.History.GetCharData()
    local color = data and data.class and RAID_CLASS_COLORS[data.class]
    return color and color:WrapTextInColorCode(name) or name
end

local OPTS = { holding = false }

local function Layout()
    local def = ns.History.GetView(curView)
    if not def then return end
    local searching = ns.HistorySearch.IsActive()
    local snap
    if searching then
        snap, OPTS.view = ns.HistorySearch.Get()
    else
        snap, OPTS.view = ns.History.Get(curView), nil
    end

    for i = 1, #viewBtns do
        Highlight(viewBtns[i], not searching and viewBtns[i].viewID == curView)
    end

    emptyText:SetText(ns.L(searching and "HISTORY_SEARCH_NONE" or "HISTORY_EMPTY"))
    if searching then
        title:SetText(snap.limited and ns.L("HISTORY_SEARCH_LIMIT_FMT"):format(snap.count)
            or ns.L("HISTORY_SEARCH_TITLE"))
        charBtn:Show()
    elseif def.shared then
        title:SetText(ns.L("HISTORY_TITLE"))
        charBtn:Hide()
    else
        title:SetText(ns.L("HISTORY_TITLE_FMT"):format(CharLabel()))
        charBtn:Show()
    end

    local contentH = Grid.Render(snap, OPTS)
    content:SetHeight(contentH)
    emptyText:SetShown(snap.count == 0)
    local total, cap = contentH + TOP_CHROME + BOTTOM_CHROME, UIParent:GetHeight()
    local g = ns.UI.ScrollGutter(scroll, total > cap + 1, SCROLLBAR_W, PAD, BOTTOM_CHROME)
    frame:SetSize(PAD * 2 + CONTENT_W + g, math.min(total, cap))
end

-- Retour à la vue normale.
local function ClearSearch()
    searchBox:SetText("")
    ns.HistorySearch.Set("")   -- OnTextChanged n'arrive qu'à l'image suivante
end

local function Build()
    frame = ns.UI.Flat(UIParent, "bg", "border")
    ns.UI.Surface(frame)
    _G["BagViewerLogHistoryFrame"] = frame
    frame:SetSize(FRAME_W, TOP_CHROME + BOTTOM_CHROME)
    ns.UI.Movable.Attach(frame, "history", "BOTTOMLEFT", 0, 0)
    frame:SetFrameStrata("DIALOG")
    frame:EnableMouse(true)
    frame:Hide()
    table.insert(UISpecialFrames, "BagViewerLogHistoryFrame")

    title = ns.UI.Font(frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"))
    title:SetPoint("TOP", frame, "TOP", 0, -20)
    ns.UI.Tint(title, "SetTextColor", "heading")

    local close = ns.UI.Button(frame, 26, 26, "X")
    close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -PAD, -10)
    close:SetScript("OnClick", function() frame:Hide() end)
    close:SetFrameLevel(close:GetFrameLevel() + 5)   -- au-dessus de la poignée

    for i, def in ipairs(ns.History.GetViews()) do
        local b = ns.UI.Button(frame, 110, 26, ns.L(def.labelKey))
        b:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD + (i - 1) * 116, -44)
        b.viewID = def.id
        b:SetScript("OnLeave", function(s) Highlight(s, s.selected) end)
        b.bvlPaint = function(s) Highlight(s, s.selected) end
        b:SetScript("OnClick", function(s)
            curView = s.viewID
            ClearSearch()
            scroll:SetVerticalScroll(0)
            Layout()
        end)
        viewBtns[i] = b
    end

    charBtn = ns.UI.IconButton(frame, 26, "personnage")
    charBtn:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -PAD, -44)
    charBtn:SetScript("OnClick", function(s) ns.Fire("HISTORY_PICK_CHAR", s) end)
    charBtn:HookScript("OnEnter", function(s)
        GameTooltip:SetOwner(s, "ANCHOR_TOP")
        GameTooltip:AddLine(ns.L("HISTORY_CHAR_TIP"), 1, 1, 1)
        GameTooltip:Show()
    end)
    charBtn:HookScript("OnLeave", GameTooltip_Hide)

    searchBox = ns.UI.SearchBox(frame, {
        hintKey = "HISTORY_SEARCH_PLACEHOLDER", helpKey = "HISTORY_SEARCH_HELP_CHAR",
        onText = ns.HistorySearch.Set,
    })
    searchBox:SetPoint("LEFT", viewBtns[#viewBtns], "RIGHT", 12, 0)
    searchBox:SetPoint("RIGHT", charBtn, "LEFT", -6, 0)

    scroll = ns.UI.ScrollFrame(frame)
    scroll:SetPoint("TOPLEFT",     frame, "TOPLEFT",     PAD, -TOP_CHROME)
    scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -(PAD + SCROLLBAR_W), BOTTOM_CHROME)

    content = CreateFrame("Frame", nil, scroll)
    content:SetSize(CONTENT_W, 1)
    scroll:SetScrollChild(content)
    IB.SetContainer(content)
    Grid = ns.UI.NewCategoryGrid({
        content = content, IB = IB, Sections = ns.UI.NewSections(),
        cols = COLS, prefix = "history:", refresh = Layout,
    })

    emptyText = ns.UI.Font(frame:CreateFontString(nil, "OVERLAY", "GameFontNormal"))
    emptyText:SetPoint("CENTER", frame, "CENTER", 0, 0)
    ns.UI.Tint(emptyText, "SetTextColor", "textDim")

    frame:SetScript("OnShow", function()
        ns.History.SetActive(true)
        Layout()
    end)
    frame:SetScript("OnHide", function()
        ClearSearch()
        searchBox:ClearFocus()
        ns.History.SetActive(false)
        IB.ReleaseAll()
    end)
end

local function Open(view)
    if not frame then Build() end
    if view and ns.History.GetView(view) then
        curView = view
        ClearSearch()
    end
    if frame:IsShown() then Layout() else frame:Show() end
end

ns.On("HISTORY_OPEN", Open)

ns.On("HISTORY_TOGGLE", function(view)
    if frame and frame:IsShown() and curView == view then
        frame:Hide()
    else
        Open(view)
    end
end)

-- Autre personnage choisi : on montre ses sacs, pas les résultats.
ns.On("HISTORY_CHANGED", function()
    if frame then ClearSearch() end
end)

ns.On("HISTORY_SEARCH_CHANGED", function()
    if not frame or not frame:IsShown() then return end
    scroll:SetVerticalScroll(0)
    Layout()
end)

-- Personnage, classement : un seul rendu par événement, fenêtre ouverte seulement.
for _, ev in ipairs({ "HISTORY_CHANGED", "ASSIGN_CHANGED", "CATEGORIES_CHANGED" }) do
    ns.On(ev, function()
        if frame and frame:IsShown() then Layout() end
    end)
end
