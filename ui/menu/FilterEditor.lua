local addonName, ns = ...

-- Éditeur de filtres d'une catégorie perso : pastilles à cocher par critère,
-- niveau d'objet (min / max) et nom. Mise en page refaite à chaque changement.
-- ns.UI.FilterEditor.Toggle(catID, page) / .Hide() ; page = onglet qui l'héberge.

local C = ns.UI.Colors

local W, H, PAD = 420, 540, 12
local CHIP_H, GAP, SECTION_GAP, HEAD_H = 22, 4, 10, 18
local MAX_SUB = 30
local CONTENT_W = W - PAD * 2 - 24
local EMPTY = {}

local SLOTS = {
    "INVTYPE_HEAD", "INVTYPE_NECK", "INVTYPE_SHOULDER", "INVTYPE_CLOAK",
    "INVTYPE_CHEST", "INVTYPE_WRIST", "INVTYPE_HAND", "INVTYPE_WAIST",
    "INVTYPE_LEGS", "INVTYPE_FEET", "INVTYPE_FINGER", "INVTYPE_TRINKET",
    "INVTYPE_WEAPON", "INVTYPE_2HWEAPON", "INVTYPE_WEAPONMAINHAND",
    "INVTYPE_WEAPONOFFHAND", "INVTYPE_SHIELD", "INVTYPE_HOLDABLE",
    "INVTYPE_RANGED", "INVTYPE_BODY", "INVTYPE_TABARD",
}
local LAST_QUALITY = 7   -- Enum.ItemQuality.Heirloom

local frame, content, title, status, clearBtn
local minBox, maxBox, nameBox
local chips, heads, nChips, nHeads = {}, {}, 0, 0
local fields = {}       -- widgets fixes : minLbl, maxLbl
local catID
local classes, subCache = nil, {}

-- ── Données Blizzard (libellés localisés par le client) ───────────
local function Classes()
    if classes then return classes end
    classes = {}
    local seen = {}
    for _, id in pairs(Enum.ItemClass) do
        if not seen[id] then
            seen[id] = true
            local label = C_Item.GetItemClassInfo(id)
            if label and label ~= "" then classes[#classes + 1] = { id = id, label = label } end
        end
    end
    table.sort(classes, function(a, b) return a.id < b.id end)
    return classes
end

local function SubClasses(classID)
    local list = subCache[classID]
    if not list then
        list = {}
        for sub = 0, MAX_SUB do
            local label = C_Item.GetItemSubClassInfo(classID, sub)
            if label and label ~= "" then list[#list + 1] = { id = sub, label = label } end
        end
        subCache[classID] = list
    end
    return list
end

-- ── Pastilles ─────────────────────────────────────────────────────
local function Paint(b)
    local bd = b.on and C.btnHoverBorder or C.btnBorder
    local bg = b.on and C.btnHoverBg or C.btnBg
    b:SetBackdropColor(bg[1], bg[2], bg[3], bg[4])
    b:SetBackdropBorderColor(bd[1], bd[2], bd[3], 1)
    local tc = b.color or (b.on and C.text or C.btnText)
    b.label:SetTextColor(tc[1], tc[2], tc[3], 1)
end

local function AcquireChip()
    nChips = nChips + 1
    local b = chips[nChips]
    if not b then
        b = ns.UI.Button(content, 40, CHIP_H, "")
        b:SetScript("OnLeave", Paint)
        b:SetScript("OnClick", function(s) s.click() end)
        chips[nChips] = b
    end
    return b
end

local function Head(text, y)
    nHeads = nHeads + 1
    local fs = heads[nHeads]
    if not fs then
        fs = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        heads[nHeads] = fs
    end
    fs:ClearAllPoints()
    fs:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
    fs:SetText(text)
    fs:Show()
    return y + HEAD_H
end

-- entries = { { label, on, color, click } } ; renvoie le y sous la dernière rangée.
local function Chips(entries, y)
    local x = 0
    for i = 1, #entries do
        local e = entries[i]
        local b = AcquireChip()
        b.label:SetText(e.label)
        local w = math.ceil(b.label:GetStringWidth()) + 16
        b:SetWidth(w)
        if x > 0 and x + w > CONTENT_W then
            x = 0
            y = y + CHIP_H + GAP
        end
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", content, "TOPLEFT", x, -y)
        b.on, b.color, b.click = e.on, e.color, e.click
        Paint(b)
        b:Show()
        x = x + w + GAP
    end
    return y + CHIP_H + SECTION_GAP
end

local function Toggler(field, key)
    return function() ns.Filter.Toggle(catID, field, key) end
end

-- ── Contenu ───────────────────────────────────────────────────────
local function ClassEntries(f)
    local out = {}
    for _, cl in ipairs(Classes()) do
        out[#out + 1] = {
            label = cl.label, on = f.class and f.class[cl.id] or false,
            click = Toggler("class", cl.id),
        }
    end
    return out
end

local function SubEntries(f, classID)
    local out = {}
    for _, sc in ipairs(SubClasses(classID)) do
        local key = ns.Filter.SubKey(classID, sc.id)
        out[#out + 1] = {
            label = sc.label, on = f.sub and f.sub[key] or false,
            click = Toggler("sub", key),
        }
    end
    return out
end

local function SlotEntries(f)
    local out = {}
    for _, key in ipairs(SLOTS) do
        out[#out + 1] = {
            label = _G[key] or key, on = f.slot and f.slot[key] or false,
            click = Toggler("slot", key),
        }
    end
    return out
end

local function QualityEntries(f)
    local out = {}
    for q = 0, LAST_QUALITY do
        local r, g, b = C_Item.GetItemQualityColor(q)
        out[#out + 1] = {
            label = _G["ITEM_QUALITY" .. q .. "_DESC"] or tostring(q),
            on = f.quality and f.quality[q] or false,
            color = { r, g, b }, click = Toggler("quality", q),
        }
    end
    return out
end

local function Place(widget, x, y)
    widget:ClearAllPoints()
    widget:SetPoint("TOPLEFT", content, "TOPLEFT", x, -y)
end

local function SetBox(box, value)
    if not box:HasFocus() then box:SetText(value and tostring(value) or "") end
end

local function Refresh()
    local def = catID and ns.GetCategory(catID)
    if not def then
        frame:Hide()
        return
    end
    local f = ns.Filter.Get(catID) or EMPTY
    title:SetText(ns.L("FILTER_TITLE_FMT"):format(ns.GetCategoryLabel(def)))
    status:SetShown(ns.Filter.Count(catID) == 0)
    clearBtn:SetEnabled(ns.Filter.Count(catID) > 0)
    clearBtn:SetAlpha(ns.Filter.Count(catID) > 0 and 1 or 0.4)

    nChips, nHeads = 0, 0
    local y = Head(ns.L("FILTER_TYPE"), 0)
    y = Chips(ClassEntries(f), y)

    for _, cl in ipairs(Classes()) do
        if f.class and f.class[cl.id] and #SubClasses(cl.id) > 0 then
            y = Head(ns.L("FILTER_SUBTYPE_FMT"):format(cl.label), y)
            y = Chips(SubEntries(f, cl.id), y)
        end
    end

    y = Head(ns.L("FILTER_SLOT"), y)
    y = Chips(SlotEntries(f), y)
    y = Head(ns.L("FILTER_QUALITY"), y)
    y = Chips(QualityEntries(f), y)

    y = Head(ns.L("FILTER_ILVL"), y)
    Place(fields.minLbl, 0, y + 5)
    Place(minBox, 34, y)
    Place(fields.maxLbl, 124, y + 5)
    Place(maxBox, 158, y)
    SetBox(minBox, f.ilvlMin)
    SetBox(maxBox, f.ilvlMax)
    y = y + 24 + SECTION_GAP

    y = Head(ns.L("FILTER_NAME"), y)
    Place(nameBox, 0, y)
    SetBox(nameBox, f.name)
    y = y + 24 + SECTION_GAP

    for i = nChips + 1, #chips do chips[i]:Hide() end
    for i = nHeads + 1, #heads do heads[i]:Hide() end
    content:SetHeight(y)
end

-- ── Fenêtre ───────────────────────────────────────────────────────
local function RangeBox()
    local box = ns.UI.EditBox(content, 24, 5)
    box:SetNumeric(true)
    box:SetWidth(60)
    return box
end

local function Build(page)
    frame = ns.UI.Flat(page, "bg", "border")
    frame:SetFrameStrata("DIALOG")
    frame:SetSize(W, H)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:Hide()

    title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", PAD, -16)
    title:SetPoint("TOPRIGHT", -(PAD + 34), -16)
    title:SetJustifyH("LEFT")
    title:SetWordWrap(false)
    title:SetTextColor(C.accent[1], C.accent[2], C.accent[3], 1)

    local close = ns.UI.Button(frame, 26, 26, "X")
    close:SetPoint("TOPRIGHT", -PAD, -10)
    close:SetScript("OnClick", function() frame:Hide() end)

    local hint = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hint:SetPoint("TOPLEFT", PAD, -42)
    hint:SetPoint("TOPRIGHT", -PAD, -42)
    hint:SetJustifyH("LEFT")
    hint:SetJustifyV("TOP")
    hint:SetHeight(44)
    hint:SetTextColor(C.textDim[1], C.textDim[2], C.textDim[3], 1)
    hint:SetText(ns.L("FILTER_HINT"))

    local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", PAD, -90)
    scroll:SetPoint("BOTTOMRIGHT", -(PAD + 24), PAD + 38)
    content = CreateFrame("Frame", nil, scroll)
    content:SetSize(CONTENT_W, 1)
    scroll:SetScrollChild(content)

    fields.minLbl = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fields.minLbl:SetText(ns.L("FILTER_MIN"))
    fields.maxLbl = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fields.maxLbl:SetText(ns.L("FILTER_MAX"))

    local function ApplyRange(box, which)
        local v = tonumber(box:GetText())
        local f = ns.Filter.Get(catID)
        if v ~= (f and f[which]) then ns.Filter.SetRange(catID, which, v) end
    end
    minBox, maxBox = RangeBox(), RangeBox()
    minBox:HookScript("OnEditFocusLost", function(s) ApplyRange(s, "ilvlMin") end)
    maxBox:HookScript("OnEditFocusLost", function(s) ApplyRange(s, "ilvlMax") end)

    nameBox = ns.UI.EditBox(content, 24, 30)
    nameBox:SetWidth(CONTENT_W - 8)
    nameBox:HookScript("OnEditFocusLost", function(s)
        local f = ns.Filter.Get(catID)
        local text = strtrim(s:GetText())
        if text ~= ((f and f.name) or "") then ns.Filter.SetName(catID, text) end
    end)

    status = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    status:SetPoint("BOTTOMLEFT", PAD, PAD + 8)
    status:SetPoint("BOTTOMRIGHT", -(PAD + 120), PAD + 8)
    status:SetJustifyH("LEFT")
    status:SetTextColor(C.textDim[1], C.textDim[2], C.textDim[3], 1)
    status:SetText(ns.L("FILTER_NONE"))

    clearBtn = ns.UI.Button(frame, 112, 26, ns.L("FILTER_CLEAR"))
    clearBtn:SetPoint("BOTTOMRIGHT", -PAD, PAD)
    clearBtn:SetScript("OnClick", function() ns.Filter.Clear(catID) end)

    frame:SetScript("OnShow", Refresh)
end

ns.UI.FilterEditor = {}

-- Ouvre l'éditeur sur catID, le ferme s'il est déjà sur cette catégorie.
function ns.UI.FilterEditor.Toggle(id, page)
    if not frame then Build(page) end
    if frame:IsShown() and catID == id then
        frame:Hide()
        return
    end
    catID = id
    frame:ClearAllPoints()
    frame:SetPoint("TOPRIGHT", page:GetParent(), "TOPLEFT", -8, 0)
    if frame:IsShown() then Refresh() else frame:Show() end
end

function ns.UI.FilterEditor.Hide()
    if frame then frame:Hide() end
end

ns.On("CATEGORIES_CHANGED", function()
    if frame and frame:IsShown() then Refresh() end
end)
