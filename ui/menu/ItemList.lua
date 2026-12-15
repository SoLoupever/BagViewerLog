local addonName, ns = ...

-- Objets classés à la main dans une catégorie : grille de tuiles (icône, bordure
-- de qualité, niveau d'objet). Clic droit : retirer.
-- ns.UI.NewItemList(parent, cfg)
-- cfg = { getItems(catID, out), onRemove(itemID) }. Tailles : posées par l'appelant.

local C = ns.UI.Colors

local TILE, GAP = 30, 4
local TILE_BACKDROP = {
    bgFile   = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    edgeSize = 1,
}
local probe = {}   -- entrée jetable pour ns.ItemLevel.Get (l'ID tient lieu de lien)

function ns.UI.NewItemList(parent, cfg)
    local L = {}

    local scroll = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    L.scroll = scroll
    local content = CreateFrame("Frame", nil, scroll)
    scroll:SetScrollChild(content)

    local empty = scroll:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    empty:SetPoint("TOP", scroll, "TOP", 0, -10)
    empty:SetTextColor(C.textDim[1], C.textDim[2], C.textDim[3], 1)
    empty:SetText(ns.L("MENU_ITEMS_EMPTY"))
    empty:Hide()

    local tiles, ids = {}, {}
    local ev = CreateFrame("Frame", nil, parent)
    local listening = false

    local function Layout()
        local cols = math.max(1, math.floor((scroll:GetWidth() + GAP) / (TILE + GAP)))
        for i = 1, #ids do
            local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
            tiles[i]:ClearAllPoints()
            tiles[i]:SetPoint("TOPLEFT", content, "TOPLEFT", col * (TILE + GAP), -row * (TILE + GAP))
        end
        content:SetHeight(math.max(1, math.ceil(#ids / cols) * (TILE + GAP) - GAP))
    end

    scroll:SetScript("OnSizeChanged", function(_, w)
        content:SetWidth(w)
        Layout()
    end)

    -- Qualité pas encore en cache client : demandée, remplie à la réponse.
    local function Fill(t)
        local id = t.itemID
        local quality = C_Item.GetItemQualityByID(id)
        local r, g, b = C.innerBorder[1], C.innerBorder[2], C.innerBorder[3]
        if quality then
            r, g, b = C_Item.GetItemQualityColor(quality)
            t.pending = false
        else
            t.pending = true
            C_Item.RequestLoadItemDataByID(id)
        end
        t:SetBackdropBorderColor(r, g, b, 1)

        probe.link, probe.classID = id, select(6, C_Item.GetItemInfoInstant(id))
        local ilvl = ns.ItemLevel.Get(probe)
        t.ilvl:SetText(ilvl or "")
    end

    local function Listen(on)
        if on == listening then return end
        listening = on
        if on then ev:RegisterEvent("ITEM_DATA_LOAD_RESULT")
        else ev:UnregisterEvent("ITEM_DATA_LOAD_RESULT") end
    end

    ev:SetScript("OnEvent", function(_, _, itemID)
        local pending = false
        for i = 1, #ids do
            local t = tiles[i]
            if t.pending then
                if t.itemID == itemID then Fill(t) end
                pending = pending or t.pending
            end
        end
        if not pending then Listen(false) end
    end)

    local function CreateTile()
        local t = CreateFrame("Button", nil, content, "BackdropTemplate")
        t:SetSize(TILE, TILE)
        t:SetBackdrop(TILE_BACKDROP)
        t:SetBackdropColor(C.bg[1], C.bg[2], C.bg[3], 1)
        t:RegisterForClicks("RightButtonUp")

        t.icon = t:CreateTexture(nil, "ARTWORK")
        t.icon:SetPoint("TOPLEFT", 1, -1)
        t.icon:SetPoint("BOTTOMRIGHT", -1, 1)
        t.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)

        t.ilvl = t:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
        t.ilvl:SetPoint("BOTTOM", 0, 2)

        t:SetScript("OnClick", function(s) cfg.onRemove(s.itemID) end)
        t:SetScript("OnEnter", function(s)
            GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
            GameTooltip:SetItemByID(s.itemID)
            GameTooltip:AddLine(ns.L("MENU_TILE_REMOVE"), 0.65, 0.62, 0.55)
            GameTooltip:Show()
        end)
        t:SetScript("OnLeave", GameTooltip_Hide)
        return t
    end

    -- catID nil : rien à lister.
    function L.Set(catID)
        if catID then cfg.getItems(catID, ids) else wipe(ids) end
        local pending = false
        for i = 1, #ids do
            local t = tiles[i]
            if not t then
                t = CreateTile()
                tiles[i] = t
            end
            t.itemID = ids[i]
            t.icon:SetTexture(C_Item.GetItemIconByID(ids[i]))
            Fill(t)
            pending = pending or t.pending
            t:Show()
        end
        for i = #ids + 1, #tiles do tiles[i]:Hide() end
        Layout()
        empty:SetShown(catID ~= nil and #ids == 0)
        Listen(pending)
    end

    return L
end
