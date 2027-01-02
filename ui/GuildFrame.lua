local addonName, ns = ...

-- Cadre du coffre de guilde : onglets et objets viennent de ns.Guild, les
-- emplacements sont de vrais boutons (dépôt / retrait natifs). Vue fusionnée
-- par catégories, ou filtrée sur un onglet (barre d'onglets).
-- La hauteur suit le contenu ; taille réglable par la poignée.
-- Journal, infos et achat d'onglet : cadre Blizzard (événement
-- GUILD_BLIZZARD_REQUESTED, géré par core/ReplaceGuild.lua).

local IB = ns.UI.NewItemButtons()

local COLS, SLOT, GAP, PAD = 20, 37, 4, 12
local MIN_COLS = 14   -- le pied (boutons, or, poignée) tient sur cette largeur
local TAB_STEP = 88   -- pas des boutons d'onglets (ui/guild/TabBar.lua)
local SCROLLBAR_W = 24
local TOP_CHROME, BOTTOM_CHROME = 80, 52

local function ContentW(cols) return cols * SLOT + (cols - 1) * GAP end
local CONTENT_W = ContentW(COLS)
local FRAME_W   = PAD * 2 + CONTENT_W + SCROLLBAR_W

-- Dimensions vues par la poignée (ui/widgets/ResizeGrip.lua).
local M = {
    id = "guild", bodyX = PAD, scrollW = SCROLLBAR_W, pad = PAD,
    slot = SLOT, gap = GAP, fitCols = MIN_COLS,
}

local frame, content, scroll, emptyText, title, Grid, tabBar, footer
local keepInteraction = false
local capH   -- hauteur max choisie (ns.Resize), nil : écran
local gridCols, gridW = COLS, CONTENT_W   -- colonnes et largeur de grille affichées

local function Title()
    local name = GetGuildInfo("player")
    title:SetText(name and ns.L("GUILD_TITLE_FMT"):format(name) or ns.L("GUILD_TITLE"))
end

-- Applique la taille choisie : colonnes (largeur) et hauteur max.
local function ApplySize()
    local cols, maxH = ns.Resize.Get(M.id)
    cols = math.max(M.fitCols, cols or COLS)
    capH = maxH
    if cols == gridCols then return end
    gridCols, gridW = cols, ContentW(cols)
    content:SetWidth(gridW)
    Grid.SetMetrics(ns.UI.GetMetrics("standard"), cols)
end

local function Layout()
    local snap = ns.Guild.Get()
    local tabs = ns.Guild.GetTabs()
    local shown = 0   -- onglets lisibles
    for i = 1, #tabs do
        if tabs[i].canView then shown = shown + 1 end
    end
    -- « Tous » et les onglets tiennent sur une rangée.
    M.fitCols = math.max(MIN_COLS, math.ceil((shown + 1) * TAB_STEP / (SLOT + GAP)))
    ApplySize()

    tabBar.Update(tabs, ns.Guild.GetFilter())
    footer.Update()

    local contentH = Grid.Render(snap, { holding = ns.Cursor.GetItemID() ~= nil })
    content:SetHeight(contentH)
    emptyText:SetShown(shown == 0)
    -- La fenêtre suit le contenu, plafonnée à la hauteur choisie ou à l'écran.
    local total = contentH + TOP_CHROME + BOTTOM_CHROME
    local cap = math.min(capH or math.huge, UIParent:GetHeight())
    local g = ns.UI.ScrollGutter(scroll, total > cap + 1, SCROLLBAR_W, PAD, BOTTOM_CHROME)
    frame:SetSize(PAD * 2 + gridW + g, math.min(total, cap))
end

local function Build()
    frame = ns.UI.Flat(UIParent, "bg", "border")
    ns.UI.Surface(frame)
    _G["BagViewerLogGuildFrame"] = frame
    frame:SetSize(FRAME_W, TOP_CHROME + BOTTOM_CHROME)
    ns.UI.Movable.Attach(frame, "guild", "BOTTOMLEFT", 0, 0)
    frame:SetFrameStrata("DIALOG")
    frame:EnableMouse(true)
    frame:Hide()
    table.insert(UISpecialFrames, "BagViewerLogGuildFrame")

    title = ns.UI.Font(frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"))
    title:SetPoint("TOP", frame, "TOP", 0, -20)
    ns.UI.Tint(title, "SetTextColor", "heading")

    local close = ns.UI.Button(frame, 26, 26, "X")
    close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -PAD, -10)
    close:SetScript("OnClick", function() frame:Hide() end)
    close:SetFrameLevel(close:GetFrameLevel() + 5)   -- au-dessus de la poignée

    tabBar = ns.UI.GuildTabBar.New(frame, function(index) ns.Guild.SetFilter(index) end)
    footer = ns.UI.GuildFooter.New(frame, function() ns.Fire("GUILD_BLIZZARD_REQUESTED") end)

    scroll = ns.UI.ScrollFrame(frame)
    scroll:SetPoint("TOPLEFT",     frame, "TOPLEFT",     PAD, -TOP_CHROME)
    scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -(PAD + SCROLLBAR_W), BOTTOM_CHROME)

    content = CreateFrame("Frame", nil, scroll)
    content:SetSize(CONTENT_W, 1)
    scroll:SetScrollChild(content)
    IB.SetContainer(content)
    Grid = ns.UI.NewCategoryGrid({
        content = content, IB = IB, Sections = ns.UI.NewSections(),
        cols = COLS, prefix = "guild:", refresh = Layout, usePlus = true,
    })

    local grip = ns.UI.ResizeGrip.New(frame, {
        frame   = function() return frame end,
        metrics = function() return M end,
        gutter  = function() return scroll.bvlGutter end,
        descKey = "BANK_RESIZE_DESC",
    })
    grip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PAD, PAD)

    emptyText = ns.UI.Font(frame:CreateFontString(nil, "OVERLAY", "GameFontNormal"))
    emptyText:SetPoint("CENTER", frame, "CENTER", 0, 0)
    ns.UI.Tint(emptyText, "SetTextColor", "textDim")
    emptyText:SetText(ns.L("GUILD_NO_TABS"))

    frame:SetScript("OnShow", function()
        ns.Guild.SetActive(true)
        Title()
        Layout()
    end)
    frame:SetScript("OnHide", function()
        ns.Guild.SetActive(false)
        IB.ReleaseAll()
        -- ÉCHAP ou X : l'interaction avec le coffre se ferme aussi.
        if not keepInteraction then CloseGuildBankFrame() end
        keepInteraction = false
    end)

    -- Un seul rendu par image, même si plusieurs événements arrivent ensemble.
    local queued = false
    local function QueueLayout()
        if queued then return end
        queued = true
        C_Timer.After(0, function()
            queued = false
            if frame:IsShown() then Layout() end
        end)
    end
    for _, ev in ipairs({ "GUILD_CHANGED", "GUILD_MONEY_CHANGED", "CURSOR_ITEM_CHANGED",
                          "ASSIGN_CHANGED", "CATEGORIES_CHANGED" }) do
        ns.On(ev, QueueLayout)
    end
    -- Rendu immédiat : la poignée relit la taille du cadre juste après.
    ns.On("RESIZE_CHANGED", function(id)
        if id == M.id and frame:IsShown() then Layout() end
    end)
end

-- ── API du cadre ──────────────────────────────────────────────────
ns.UI.Guild = {}

function ns.UI.Guild.Show()
    if not frame then Build() end
    frame:Show()
end

-- Construit le cadre sans l'afficher.
function ns.UI.Guild.Preload()
    if not frame then Build() end
end

-- keep : masque la vue sans fermer l'interaction (passage au cadre Blizzard).
function ns.UI.Guild.Hide(keep)
    if not frame then return end
    keepInteraction = keep and frame:IsShown() or false
    frame:Hide()
end
