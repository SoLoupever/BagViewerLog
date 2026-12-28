local addonName, ns = ...

-- Cadre de banque (personnage / bataillon) : types et onglets viennent de
-- ns.Bank, les emplacements sont de vrais boutons (dépôt / retrait natifs).
-- Tous les onglets du type actif sont fusionnés en une seule vue par catégories ;
-- en mode compact, une barre d'onglets permet d'afficher un seul onglet ;
-- la vue multi-onglets affiche une section par onglet (ns.BankTabs).
-- Les boutons de la barre "bankbar" viennent du registre de widgets.
-- La hauteur suit le contenu.

local C  = ns.UI.Colors
local IB = ns.UI.NewItemButtons()

local COLS, SLOT, GAP, PAD = 20, 37, 4, 12
local MIN_COLS = 14   -- barre de boutons et pied tiennent sur cette largeur
local SCROLLBAR_W = 24
local TOP_CHROME, BOTTOM_CHROME = 80, 52
local TAB_ROW_H = 30   -- barre d'onglets (mode compact)

local function ContentW(cols) return cols * SLOT + (cols - 1) * GAP end
local CONTENT_W = ContentW(COLS)
local FRAME_W   = PAD * 2 + CONTENT_W + SCROLLBAR_W

-- Dimensions vues par la poignée (ui/widgets/ResizeGrip.lua).
local M = {
    id = "bank", bodyX = PAD, scrollW = SCROLLBAR_W, pad = PAD,
    slot = SLOT, gap = GAP, fitCols = MIN_COLS,
}

local frame, content, emptyText, Grid, scroll, tabBar, moneyFooter
local typeBtns = {}
local curType
local topChrome = TOP_CHROME
local capH   -- hauteur max choisie (ns.Resize), nil : écran
local gridW = CONTENT_W   -- largeur de grille choisie
local EMPTY_SNAP = { groups = {}, free = {}, slots = {}, numTabs = 0 }
local OPTS = {}

local Refresh

-- ── Boutons ───────────────────────────────────────────────────────
local function Highlight(btn, on)
    local c = on and C.btnHoverBorder or C.btnBorder
    btn:SetBackdropBorderColor(c[1], c[2], c[3], 1)
    btn.selected = on
end

local SwitchType

local function GetTypeButton(i)
    local b = typeBtns[i]
    if not b then
        b = ns.UI.Button(frame, 110, 26, "")
        b:SetScript("OnLeave", function(s) Highlight(s, s.selected) end)
        b.bvlPaint = function(s) Highlight(s, s.selected) end
        b:SetScript("OnClick", function(s) SwitchType(s.typeID) end)
        typeBtns[i] = b
    end
    return b
end

-- ── Grille ────────────────────────────────────────────────────────
local function SetTopChrome(h)
    if h == topChrome then return end
    topChrome = h
    scroll:ClearAllPoints()
    scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -h)
    ns.UI.ScrollGutter(scroll, true, SCROLLBAR_W, PAD, BOTTOM_CHROME)   -- ajusté par Layout
end

local function Layout()
    local def = curType and ns.Bank.GetType(curType)
    local snap = def and ns.Bank.Get(curType) or EMPTY_SNAP

    -- Mode compact : barre d'onglets, un onglet choisi = vue par emplacements.
    local multi = snap.numTabs > 0 and ns.BankTabs.IsMulti()
    local tabs = not multi and ns.Compact.IsEnabled() and snap.numTabs > 0 and ns.Bank.GetTabs(curType)
    OPTS.view = nil
    if multi then
        tabBar.Hide()
        OPTS.view = ns.BankTabs.GetMultiView(ns.Bank.GetTabs(curType))
    elseif tabs then
        local index, tab = ns.BankTabs.Resolve(tabs)
        tabBar.Update(tabs, index)
        if tab then OPTS.view = ns.BankTabs.GetView(tab) end
    else
        tabBar.Hide()
    end
    SetTopChrome(tabs and TOP_CHROME + TAB_ROW_H or TOP_CHROME)

    OPTS.holding = ns.Cursor.GetItemID() ~= nil
    OPTS.pickFree = ns.UI.DropZone.PickFree
    local contentH = Grid.Render(snap, OPTS)
    content:SetHeight(contentH)
    emptyText:SetShown(snap.numTabs == 0)
    -- La fenêtre suit le contenu, plafonnée à la hauteur de l'écran.
    local total = contentH + topChrome + BOTTOM_CHROME
    local cap = math.min(capH or math.huge, UIParent:GetHeight())
    local g = ns.UI.ScrollGutter(scroll, total > cap + 1, SCROLLBAR_W, PAD, BOTTOM_CHROME)
    frame:SetWidth(PAD * 2 + gridW + g)
    frame:SetHeight(math.min(total, cap))
end

-- Applique la taille choisie : colonnes (largeur) et hauteur max.
local function ApplySize()
    local cols, maxH = ns.Resize.Get(M.id)
    cols = math.max(MIN_COLS, cols or COLS)
    capH = maxH
    gridW = ContentW(cols)
    content:SetWidth(gridW)
    Grid.SetMetrics(ns.UI.GetMetrics("standard"), cols)
end

function SwitchType(id)
    curType = id
    ns.Fire("BANK_TYPE_CHANGED", id)
    Refresh()
end

Refresh = function()
    local types = ns.Bank.GetTypes()

    -- Type initial : dernier type consulté s'il est disponible, sinon le premier.
    if not (curType and ns.Bank.GetType(curType)) then
        curType = types[1] and types[1].id
        local saved = ns.BankMemory.Get()
        for _, d in ipairs(types) do
            if d.id == saved then curType = d.id end
        end
    end

    for i, def in ipairs(types) do
        local b = GetTypeButton(i)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD + (i - 1) * 116, -44)
        b.label:SetText(ns.L(def.labelKey))
        b.typeID = def.id
        Highlight(b, def.id == curType)
        b:Show()
    end
    for i = #types + 1, #typeBtns do typeBtns[i]:Hide() end

    local bankType = curType and ns.Bank.GetType(curType).bankType
    moneyFooter.Update(bankType)
    Layout()
    ns.Fire("BANK_VIEWED", bankType)
end

-- ── Construction ──────────────────────────────────────────────────
local function Build()
    frame = ns.UI.Flat(UIParent, "bg", "border")
    ns.UI.Surface(frame)
    _G["BagViewerLogBankFrame"] = frame
    frame:SetSize(FRAME_W, TOP_CHROME + BOTTOM_CHROME)
    ns.UI.Movable.Attach(frame, "bank", "BOTTOMLEFT", 0, 0)
    frame:SetFrameStrata("DIALOG")   -- au-dessus du chat (HIGH)
    frame:EnableMouse(true)
    ns.UI.DropZone.Attach(frame, function()
        local snap = curType and ns.Bank.Get(curType)
        return snap and snap.free
    end)
    frame:Hide()
    table.insert(UISpecialFrames, "BagViewerLogBankFrame")

    local title = ns.UI.Font(frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"))
    title:SetPoint("TOP", frame, "TOP", 0, -20)
    ns.UI.Tint(title, "SetTextColor", "heading")
    title:SetText(ns.L("BANK_TITLE"))

    local close = ns.UI.Button(frame, 26, 26, "X")
    close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -PAD, -10)
    close:SetScript("OnClick", function() frame:Hide() end)
    close:SetFrameLevel(close:GetFrameLevel() + 5)   -- au-dessus de la poignée

    local bar = CreateFrame("Frame", nil, frame)
    bar:SetSize(300, 26)
    bar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -PAD, -44)
    ns.UI.PlaceArea("bankbar", bar)

    tabBar = ns.UI.GuildTabBar.New(frame, function(index)
        local tab = index and ns.Bank.GetTabs(curType)[index]
        ns.BankTabs.Set(tab and tab.ID)
    end, { y = -(TOP_CHROME - 6), allKey = "BANK_TAB_ALL", always = true })

    local deposit = ns.UI.Button(frame, 160, 26, ns.L("BANK_DEPOSIT"))
    deposit:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", PAD, PAD)
    deposit:SetScript("OnClick", function()
        local def = curType and ns.Bank.GetType(curType)
        if def then C_Bank.AutoDepositItemsIntoBank(def.bankType) end
    end)

    moneyFooter = ns.UI.BankMoneyFooter.New(frame, deposit)

    scroll = ns.UI.ScrollFrame(frame)
    scroll:SetPoint("TOPLEFT",     frame, "TOPLEFT",     PAD, -TOP_CHROME)
    scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -(PAD + SCROLLBAR_W), BOTTOM_CHROME)

    content = CreateFrame("Frame", nil, scroll)
    content:SetSize(CONTENT_W, 1)
    scroll:SetScrollChild(content)
    IB.SetContainer(content)
    Grid = ns.UI.NewCategoryGrid({
        content = content, IB = IB, Sections = ns.UI.NewSections(),
        cols = COLS, prefix = "bank:", refresh = Refresh, usePlus = true,
    })

    local grip = ns.UI.ResizeGrip.New(frame, {
        frame   = function() return frame end,
        metrics = function() return M end,
        gutter  = function() return scroll.bvlGutter end,
        descKey = "BANK_RESIZE_DESC",
    })
    grip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PAD, PAD)
    ApplySize()

    emptyText = ns.UI.Font(frame:CreateFontString(nil, "OVERLAY", "GameFontNormal"))
    emptyText:SetPoint("CENTER", frame, "CENTER", 0, 0)
    ns.UI.Tint(emptyText, "SetTextColor", "textDim")
    emptyText:SetText(ns.L("BANK_NO_TABS"))

    frame:SetScript("OnShow", function()
        curType = nil
        ns.Bank.SetActive(true)
        Refresh()
    end)
    frame:SetScript("OnHide", function()
        ns.Bank.SetActive(false)
        IB.ReleaseAll()
        -- ÉCHAP ou X : l'interaction banquier se ferme aussi.
        C_Bank.CloseBankFrame()
    end)

    ns.On("BANK_CHANGED", function()
        if frame:IsShown() then Refresh() end
    end)
    ns.On("COMPACT_CHANGED", function()
        if frame:IsShown() then Layout() end
    end)
    ns.On("RESIZE_CHANGED", function(id)
        if id ~= M.id then return end
        ApplySize()
        if frame:IsShown() then Layout() end
    end)
    ns.On("BANK_TAB_CHANGED", function()
        if not frame:IsShown() then return end
        scroll:SetVerticalScroll(0)
        Layout()
    end)

    -- Objet tenu au curseur ("+") et changements de classement : un seul
    -- rendu par image, même si plusieurs événements arrivent ensemble.
    local queued = false
    local function QueueLayout()
        if queued then return end
        queued = true
        C_Timer.After(0, function()
            queued = false
            if frame:IsShown() then Layout() end
        end)
    end
    for _, ev in ipairs({ "CURSOR_ITEM_CHANGED", "ASSIGN_CHANGED", "CATEGORIES_CHANGED",
                          "LOCK_CHANGED" }) do
        ns.On(ev, QueueLayout)
    end
end

-- ── API du cadre ──────────────────────────────────────────────────
ns.UI.Bank = {}

function ns.UI.Bank.Show()
    if not frame then Build() end
    frame:Show()
end

function ns.UI.Bank.Hide()
    if frame then frame:Hide() end
end

-- Construit le cadre sans l'afficher.
function ns.UI.Bank.Preload()
    if not frame then Build() end
end
