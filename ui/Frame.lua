local addonName, ns = ...

-- Cadre principal : coque, zones de widgets et disposition des catégories.
-- Les widgets viennent du registre (ui/Registry.lua), les données de
-- ns.Inventory ; ce fichier ne connaît aucun widget en particulier.

local IB = ns.UI.ItemButtons

-- Dimensions : profil "standard" ou "compact" (ui/metrics/), voir Apply.
local M
local frame, content, Grid, Layout
local curW, curG   -- largeurs de grille et de barre de défilement appliquées
local fixedW, capH   -- largeur imposée et hauteur max (taille choisie, ns.Resize)
local title, titleArea, toolbar, footer, scroll, sidebar, handle

-- ── Zones de widgets ──────────────────────────────────────────────
-- "right" : de la droite vers la gauche. "left" : de la gauche vers la droite ;
-- le widget flex remplit jusqu'au premier widget de droite.
local function PlaceArea(area, host)
    local prev
    for _, d in ipairs(ns.UI.GetWidgets(area, "right")) do
        local w = d.build(host)
        if prev then w:SetPoint("RIGHT", prev, "LEFT", -6, 0)
        else w:SetPoint("RIGHT", host, "RIGHT", 0, 0) end
        prev = w
    end
    local firstRight = prev

    prev = nil
    for _, d in ipairs(ns.UI.GetWidgets(area, "left")) do
        local w = d.build(host)
        if prev then w:SetPoint("LEFT", prev, "RIGHT", 6, 0)
        else w:SetPoint("LEFT", host, "LEFT", 0, 0) end
        if d.flex then
            if firstRight then w:SetPoint("RIGHT", firstRight, "LEFT", -6, 0)
            else w:SetPoint("RIGHT", host, "RIGHT", 0, 0) end
        end
        prev = w
    end
end

ns.UI.PlaceArea = PlaceArea

-- Zone verticale (panneau latéral) : widgets "top", de haut en bas.
local function PlaceColumn(area, host)
    local prev
    for _, d in ipairs(ns.UI.GetWidgets(area, "top")) do
        local w = d.build(host)
        local rel, point = prev or host, prev and "BOTTOMLEFT" or "TOPLEFT"
        local relR = prev and "BOTTOMRIGHT" or "TOPRIGHT"
        w:SetPoint("TOPLEFT",  rel, point, 0, prev and -6 or 0)
        w:SetPoint("TOPRIGHT", rel, relR,  0, prev and -6 or 0)
        prev = w
    end
end

-- ── Disposition ───────────────────────────────────────────────────
function Layout()
    local contentH, usedW = Grid.Render(ns.Inventory.Get(), {
        holding  = ns.Cursor.GetItemID() ~= nil,
        pickFree = ns.UI.DropZone.PickFree,
        view     = ns.View.GetCurrent(),
    })
    content:SetHeight(contentH)
    -- La largeur suit la rangée la plus large (minimum du profil).
    local w = fixedW or math.min(math.max(usedW, M.minContentW), M.contentW)
    -- La fenêtre suit le contenu, plafonnée (profil, écran).
    local total = math.max(contentH + M.topChrome + M.bottomChrome, M.minHeight or 0)
    local cap = math.min(capH or math.huge, UIParent:GetHeight())
    local g = ns.UI.ScrollGutter(scroll, total > cap + 1, M.scrollW, M.pad, M.bottomChrome)
    if w ~= curW or g ~= curG then
        curW, curG = w, g
        content:SetWidth(w)
        frame:SetWidth(M.bodyX + w + g + M.pad)
    end
    frame:SetHeight(math.min(total, cap))
end

-- Pose les zones selon le profil courant (construction, changement de mode).
local function Apply()
    M = ns.UI.CurrentMetrics()
    local cols, maxH = ns.Resize.Get(M.id)
    cols = cols and math.max(M.fitCols, cols) or nil
    fixedW = cols and (cols * M.slot + (cols - 1) * M.gap) or nil
    capH = maxH or M.maxHeight
    curW = nil   -- recalculée au prochain Layout
    frame:SetWidth(M.bodyX + (fixedW or M.contentW) + M.scrollW + M.pad)
    handle:SetHeight(M.titleH)
    frame.bvlHeaderH = M.titleH - 4
    ns.UI.RefreshSurface(frame)

    title:ClearAllPoints()
    title:SetPoint("TOP", frame, "TOP", 0, -M.titleTextY)

    titleArea:ClearAllPoints()
    titleArea:SetPoint("TOPLEFT",  frame, "TOPLEFT",  M.pad, -M.titleAreaY)
    titleArea:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -M.pad, -M.titleAreaY)

    toolbar:ClearAllPoints()
    toolbar:SetPoint("TOPLEFT",  frame, "TOPLEFT",  M.pad, -M.titleH)
    toolbar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -M.pad, -M.titleH)
    toolbar:SetHeight(M.toolbarH)

    footer:ClearAllPoints()
    footer:SetPoint("BOTTOMLEFT",  frame, "BOTTOMLEFT",  M.pad, M.pad)
    footer:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -M.pad, M.pad)
    footer:SetHeight(M.footerH)

    scroll:ClearAllPoints()
    scroll:SetPoint("TOPLEFT",     frame, "TOPLEFT",     M.bodyX, -M.topChrome)
    scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -(M.pad + M.scrollW), M.bottomChrome)
    content:SetWidth(fixedW or M.contentW)

    sidebar:SetShown(M.sideW > 0)
    if M.sideW > 0 then
        sidebar:ClearAllPoints()
        sidebar:SetPoint("TOPLEFT",    frame, "TOPLEFT",    M.pad, -M.topChrome)
        sidebar:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", M.pad, M.bottomChrome)
        sidebar:SetWidth(M.sideW)
    end

    ns.View.SetEnabled(M.views)

    Grid.SetMetrics(M, cols)
end

-- ── Construction (à la première ouverture) ────────────────────────
local function Build()
    frame = ns.UI.Flat(UIParent, "bg", "border")
    ns.UI.Surface(frame)
    _G["BagViewerLogFrame"] = frame
    frame:SetFrameStrata("HIGH")
    frame:EnableMouse(true)
    ns.UI.DropZone.Attach(frame, function() return ns.Inventory.Get().free end)
    frame:Hide()
    table.insert(UISpecialFrames, "BagViewerLogFrame")

    -- Par défaut collé en bas à droite ; la hauteur est fixée par Layout.
    handle = ns.UI.Movable.Attach(frame, "bag", "BOTTOMRIGHT", 0, 0)

    title = ns.UI.Font(frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"))
    ns.UI.Tint(title, "SetTextColor", "heading")
    local class = select(2, UnitClass("player"))
    local color = class and RAID_CLASS_COLORS[class]
    local name  = UnitName("player")
    title:SetText(string.format(ns.L("TITLE_FMT"),
        color and color:WrapTextInColorCode(name) or name))

    titleArea = CreateFrame("Frame", nil, frame)
    titleArea:SetHeight(26)
    PlaceArea("title", titleArea)

    toolbar = CreateFrame("Frame", nil, frame)
    PlaceArea("toolbar", toolbar)

    footer = CreateFrame("Frame", nil, frame)
    PlaceArea("footer", footer)

    sidebar = ns.UI.Flat(frame, "inner", "innerBorder")
    PlaceColumn("sidebar", sidebar)

    scroll = ns.UI.ScrollFrame(frame)

    content = CreateFrame("Frame", nil, scroll)
    content:SetSize(1, 1)
    scroll:SetScrollChild(content)
    IB.SetContainer(content)
    Grid = ns.UI.NewCategoryGrid({
        content = content, IB = IB, Sections = ns.UI.NewSections(),
        cols = 15, prefix = "", refresh = Layout, usePlus = true, context = true,
    })
    Apply()
    frame:SetHeight(M.topChrome + M.bottomChrome)

    frame:SetScript("OnShow", function()
        ns.Inventory.SetActive(true)
    end)
    frame:SetScript("OnHide", function()
        ns.Inventory.SetActive(false)
        IB.ReleaseAll()
        ns.Fire("FRAME_HIDDEN")
    end)

    ns.On("INVENTORY_CHANGED", function()
        if frame:IsShown() then Layout() end
    end)
    local function Reapply()
        Apply()
        if frame:IsShown() then Layout() end
    end
    ns.On("COMPACT_CHANGED", Reapply)
    ns.On("RESIZE_CHANGED", function(id)
        if id == M.id then Reapply() end
    end)
    -- Le rendu suit : VIEW_CHANGED reconstruit l'inventaire (INVENTORY_CHANGED).
    ns.On("VIEW_CHANGED", function()
        scroll:SetVerticalScroll(0)
    end)
    ns.On("CLOSE_REQUESTED", function() frame:Hide() end)
    ns.On("CURSOR_ITEM_CHANGED", function()
        if frame:IsShown() then Layout() end
    end)
end

-- ── API du cadre ──────────────────────────────────────────────────
ns.UI.Frame = {}

function ns.UI.Frame.Show()
    if not frame then Build() end
    frame:Show()
end

function ns.UI.Frame.Hide()
    if frame then frame:Hide() end
end

function ns.UI.Frame.GetFrame()
    return frame
end

-- Largeur occupée par la barre de défilement (0 si elle est masquée).
function ns.UI.Frame.GetGutter()
    return scroll and scroll.bvlGutter
end

function ns.UI.Frame.IsShown()
    return frame ~= nil and frame:IsShown()
end
