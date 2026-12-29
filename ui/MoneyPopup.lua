local addonName, ns = ...

-- Fenêtre au survol de l'or : or des autres personnages, du bataillon et total.
-- Données : ViewerLogAPI.GetGold / GetWarbandGold (module ViewerLog_Monnaie), lues
-- à l'ouverture. Plus de MAX_ROWS personnages : la molette fait défiler la liste.
-- ns.UI.MoneyPopup.Attach(anchor) : anchor = cadre survolé.

local C = ns.UI.Colors

local PAD, ROW_H, COL_GAP, MAX_ROWS = 10, 18, 24, 20
local MIN_W = 220

local frame, title, line, note, warband, total
local rows, chars = {}, {}
local offset, warGold, sum = 0, 0, 0

-- À partir d'une pièce d'or, l'argent et le cuivre n'apportent rien ici.
local function Format(copper)
    if copper >= COPPER_PER_GOLD then copper = copper - copper % COPPER_PER_GOLD end
    return GetMoneyString(copper, true)
end

local function NewRow()
    local r = CreateFrame("Frame", nil, frame)
    r:SetHeight(ROW_H)
    r.name = ns.UI.Font(r:CreateFontString(nil, "OVERLAY", "GameFontHighlight"))
    r.name:SetPoint("LEFT")
    r.gold = ns.UI.Font(r:CreateFontString(nil, "OVERLAY", "GameFontHighlight"))
    r.gold:SetPoint("RIGHT")
    return r
end

local function Build(anchor)
    frame = ns.UI.Flat(anchor, "bg", "border")
    frame:SetFrameStrata("TOOLTIP")
    frame:SetClampedToScreen(true)
    frame:Hide()

    title = ns.UI.Font(frame:CreateFontString(nil, "OVERLAY", "GameFontNormal"))
    title:SetPoint("TOPLEFT", PAD, -PAD)
    ns.UI.Tint(title, "SetTextColor", "heading")
    title:SetText(ns.L("MONEY_OTHERS"))

    note = ns.UI.Font(frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
    ns.UI.Tint(note, "SetTextColor", "textDim")

    line = frame:CreateTexture(nil, "ARTWORK")
    line:SetHeight(1)
    ns.UI.Tint(line, "SetColorTexture", "innerBorder")

    warband, total = NewRow(), NewRow()
    warband.name:SetText(ns.L("BANK_WARBAND"))
    total.name:SetText(ns.L("MONEY_TOTAL"))
end

local function Collect()
    wipe(chars)
    sum = GetMoney()
    local vl = ns.vl
    warGold = vl.GetWarbandGold and vl.GetWarbandGold() or 0
    sum = sum + warGold
    if not vl.GetGold then return end

    local me, myRealm = UnitName("player"), GetRealmName()
    vl.ForEachCharacter(function(name, realm, data)
        if name == me and realm == myRealm then return end
        local gold = vl.GetGold(name, realm) or 0
        if gold > 0 then   -- 0 : or inconnu
            chars[#chars + 1] = { name = name, realm = realm, class = data.class, gold = gold }
            sum = sum + gold
        end
    end)
    table.sort(chars, function(a, b)
        if a.gold ~= b.gold then return a.gold > b.gold end
        if a.name ~= b.name then return a.name < b.name end
        return a.realm < b.realm
    end)
end

local function Place(r, y)
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -y)
    r:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -PAD, -y)
    r:Show()
    return r.name:GetStringWidth() + COL_GAP + r.gold:GetStringWidth()
end

local function Render()
    local n = math.min(#chars, MAX_ROWS)
    offset = math.max(0, math.min(offset, #chars - n))
    local w = math.max(MIN_W, title:GetStringWidth())
    local y = PAD + ROW_H + 4

    for i = 1, n do
        local r = rows[i]
        if not r then
            r = NewRow()
            rows[i] = r
        end
        local c = chars[offset + i]
        local color = c.class and RAID_CLASS_COLORS[c.class]
        local label = c.name .. " " .. c.realm
        r.name:SetText(color and color:WrapTextInColorCode(label) or label)
        r.gold:SetText(Format(c.gold))
        w = math.max(w, Place(r, y))
        y = y + ROW_H
    end
    for i = n + 1, #rows do rows[i]:Hide() end

    local text
    if not ns.vl.GetGold then
        text = ns.L("MONEY_NO_MODULE")
    elseif n == 0 then
        text = ns.L("MONEY_NONE")
    elseif #chars > n then
        text = ns.L("MONEY_SCROLL_FMT"):format(offset + 1, offset + n, #chars)
    end
    note:SetShown(text ~= nil)
    if text then
        note:SetText(text)
        note:ClearAllPoints()
        note:SetPoint("TOPLEFT", PAD, -y - 2)
        w = math.max(w, note:GetStringWidth())
        y = y + ROW_H
    end

    y = y + 4
    line:ClearAllPoints()
    line:SetPoint("TOPLEFT", PAD, -y)
    line:SetPoint("TOPRIGHT", -PAD, -y)
    y = y + 4

    warband.gold:SetText(Format(warGold))
    w = math.max(w, Place(warband, y))
    y = y + ROW_H
    total.gold:SetText(Format(sum))
    w = math.max(w, Place(total, y))
    y = y + ROW_H

    -- Ne rétrécit pas pendant le défilement.
    frame.width = math.max(frame.width or 0, w)
    frame:SetSize(frame.width + PAD * 2, y + PAD)
end

ns.UI.MoneyPopup = {}

function ns.UI.MoneyPopup.Attach(anchor)
    anchor:EnableMouse(true)
    anchor:EnableMouseWheel(true)

    anchor:SetScript("OnEnter", function(s)
        if not frame then Build(s) end
        offset, frame.width = 0, nil
        Collect()
        Render()
        frame:ClearAllPoints()
        frame:SetPoint("BOTTOMRIGHT", s, "TOPRIGHT", 0, 6)
        frame:Show()
    end)
    anchor:SetScript("OnLeave", function()
        if frame then frame:Hide() end
    end)
    anchor:SetScript("OnHide", function()
        if frame then frame:Hide() end
    end)
    anchor:SetScript("OnMouseWheel", function(_, delta)
        if not frame or not frame:IsShown() or #chars <= MAX_ROWS then return end
        offset = offset - delta * 3
        Render()
    end)
end
