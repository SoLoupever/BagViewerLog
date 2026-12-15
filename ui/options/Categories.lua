local addonName, ns = ...

-- Onglet Catégories : liste réordonnable à gauche (flèches, glisser-déposer,
-- création) ; à droite la catégorie choisie : renommage, suppression, filtres
-- (éditeur ui/menu/FilterEditor.lua) et objets classés à la main.
-- Les catégories de base sont listées mais non modifiables. Saisie et
-- confirmation : popups Blizzard GENERIC_INPUT_BOX / GENERIC_CONFIRMATION.

local C = ns.UI.Colors
local K = ns.UI.OptionsKit

local PAD, COL_GAP, IP, STEP = 16, 16, 12, 28
local LEFT_W = 286
local FIELD_H = 28
local LIST_Y, LIST_H = FIELD_H + 38, 9 * STEP
local NEW_Y = LIST_Y + LIST_H + 12
local ACTIONS_END = 62 + 3 * (FIELD_H + 6)   -- bas des trois lignes de boutons
local BOX_H = NEW_Y + 18 + FIELD_H
local PAGE_H = BOX_H + PAD
local EMPTY = {}

local page, list, items
local selected
local btnSub, btnRename, btnDelete, btnFilter, btnAddItem, btnExport
local panelName, countPill, status, idBox

local function Prompt(text, callback)
    StaticPopup_Show("GENERIC_INPUT_BOX", nil, nil, {
        text = text, maxLetters = 20,
        callback = function(value)
            value = strtrim(value or "")
            if value ~= "" then callback(value) end
        end,
    })
end

local function SetEnabled(btn, on)
    if on then btn:Enable() else btn:Disable() end
    btn:SetAlpha(on and 1 or 0.4)
end

-- Objets du sac dans la catégorie, sous-catégories comprises.
local function Count(id)
    local groups = ns.Inventory.Get().groups
    local n = #(groups[id] or EMPTY)
    for _, kid in ipairs(ns.GetChildren(id)) do n = n + #(groups[kid.id] or EMPTY) end
    return n
end

local function Refresh()
    if selected and not ns.GetCategory(selected) then selected = nil end
    local def = selected and ns.GetCategory(selected)

    list.Refresh(selected)
    items.Set(selected)

    SetEnabled(btnSub, def ~= nil and def.parent == nil)
    SetEnabled(btnRename, def ~= nil and def.custom == true)
    SetEnabled(btnDelete, def ~= nil and def.custom == true)
    SetEnabled(btnFilter, def ~= nil and def.custom == true)
    local n = selected and ns.Filter.Count(selected) or 0
    btnFilter.label:SetText(n > 0 and ns.L("FILTER_BTN_FMT"):format(n) or ns.L("FILTER_BTN"))
    SetEnabled(btnAddItem, def ~= nil)
    SetEnabled(btnExport, def ~= nil and def.custom == true)

    panelName:SetText(def and ns.GetCategoryLabel(def) or ns.L("MENU_SELECT_HINT"))
    countPill:SetShown(def ~= nil)
    if def then
        local c = Count(selected)
        countPill:SetText(ns.L(c == 1 and "MENU_COUNT_ONE" or "MENU_COUNT_FMT"):format(c))
    end
end

local function AddItem()
    if not selected then return end
    local id = tonumber(idBox:GetText())
    if not id or not C_Item.GetItemInfoInstant(id) then
        status:SetText(ns.L("MENU_ITEM_INVALID"))
        status:Show()
        return
    end
    status:Hide()
    idBox:SetText("")
    idBox:ClearFocus()
    ns.Assign.Set(id, selected)
end

-- ── Colonne gauche : liste et création ────────────────────────────
local function BuildLeft()
    local search = ns.UI.EditBox(page, FIELD_H, 40)
    search:SetPoint("TOPLEFT", PAD, 0)
    search:SetWidth(LEFT_W)
    search:SetScript("OnTextChanged", function(s) list.SetQuery(s:GetText()) end)
    K.Placeholder(search, ns.L("MENU_SEARCH_PLACEHOLDER"))

    local hint = K.Desc(page, ns.L("MENU_HINT_ORDER"))
    hint:SetPoint("TOPLEFT", PAD, -(FIELD_H + 6))
    hint:SetWidth(LEFT_W)

    list = ns.UI.NewCategoryList(page, {
        width = LEFT_W - 24, height = LIST_H,
        getCount = Count,
        onSelect = function(id)
            selected = id
            Refresh()
        end,
        onMove = ns.Order.Move,
        onDrop = ns.Order.MoveTo,
    })
    list.scroll:SetPoint("TOPLEFT", PAD, -LIST_Y)

    local head = K.Heading(page, ns.L("MENU_NEW_LABEL"))
    head:SetPoint("TOPLEFT", PAD, -NEW_Y)

    local btnW = 88
    local newBox = ns.UI.EditBox(page, FIELD_H, 20)
    newBox:SetPoint("TOPLEFT", PAD, -(NEW_Y + 18))
    newBox:SetWidth(LEFT_W - btnW - 8)

    local function AddCategory()
        local name = strtrim(newBox:GetText() or "")
        if name == "" then return end
        newBox:SetText("")
        newBox:ClearFocus()
        ns.Custom.Add(name)
    end
    newBox:SetScript("OnEnterPressed", AddCategory)
    K.Placeholder(newBox, ns.L("MENU_NEW_PLACEHOLDER"))

    local btnNew = K.Button(page, btnW, FIELD_H, ns.L("MENU_ADD"), "primary")
    btnNew:SetPoint("TOPLEFT", PAD + LEFT_W - btnW, -(NEW_Y + 18))
    btnNew:SetScript("OnClick", AddCategory)
end

-- ── Colonne droite : catégorie choisie ────────────────────────────
local function BuildRight()
    local card = ns.UI.Flat(page, "inner", "innerBorder")
    card:SetPoint("TOPLEFT", page, "TOPLEFT", PAD + LEFT_W + COL_GAP, 0)
    card:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -PAD, PAD)

    local sel = K.Desc(card, ns.L("MENU_SELECTED"))
    sel:SetPoint("TOPLEFT", IP, -12)

    countPill = K.Pill(card, true)
    countPill:SetPoint("TOPRIGHT", -IP, -26)

    panelName = card:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    panelName:SetPoint("TOPLEFT", IP, -28)
    panelName:SetPoint("RIGHT", countPill, "LEFT", -8, 0)
    panelName:SetJustifyH("LEFT")
    panelName:SetWordWrap(false)
    panelName:SetTextColor(C.text[1], C.text[2], C.text[3], 1)

    -- Actions : deux colonnes.
    local cardW = page:GetWidth() - PAD * 2 - LEFT_W - COL_GAP
    local half = (cardW - IP * 2 - 6) / 2
    local function Action(text, col, row, style)
        local b = K.Button(card, half, FIELD_H, text, style)
        b:SetPoint("TOPLEFT", IP + col * (half + 6), -(62 + row * (FIELD_H + 6)))
        return b
    end

    btnSub = Action(ns.L("MENU_SUB"), 0, 0)
    btnSub:SetScript("OnClick", function()
        local parent = selected
        Prompt(ns.L("MENU_PROMPT_SUB"), function(name) ns.Custom.Add(name, parent) end)
    end)

    btnRename = Action(ns.L("MENU_RENAME"), 1, 0)
    btnRename:SetScript("OnClick", function()
        local id = selected
        Prompt(ns.L("MENU_PROMPT_RENAME"), function(name) ns.Custom.Rename(id, name) end)
    end)

    btnFilter = Action(ns.L("FILTER_BTN"), 0, 1)
    btnFilter:SetScript("OnClick", function()
        if selected then ns.UI.FilterEditor.Toggle(selected, page) end
    end)

    btnDelete = Action(ns.L("MENU_DELETE"), 1, 1, "danger")
    btnDelete:SetScript("OnClick", function()
        local id = selected
        local def = id and ns.GetCategory(id)
        if not def then return end
        StaticPopup_Show("GENERIC_CONFIRMATION", nil, nil, {
            text = ns.L("MENU_CONFIRM_DELETE"),
            text_arg1 = ns.GetCategoryLabel(def),
            callback = function() ns.Custom.Remove(id) end,
        })
    end)

    -- Partage : export de la catégorie, import d'un texte collé.
    btnExport = Action(ns.L("SHARE_EXPORT"), 0, 2)
    btnExport:SetScript("OnClick", function()
        local def = selected and ns.GetCategory(selected)
        local text = def and ns.Share.Export(selected)
        if text then ns.UI.ShareDialog.Export(ns.GetCategoryLabel(def), text) end
    end)

    local btnImport = Action(ns.L("SHARE_IMPORT"), 1, 2)
    btnImport:SetScript("OnClick", function()
        ns.UI.ShareDialog.Import(function(text)
            local id, cats, items = ns.Share.Import(text)
            if not id then return false, ns.L(cats) end
            selected = id
            Refresh()
            return true, ns.L("SHARE_OK_FMT"):format(cats, items)
        end)
    end)

    -- Objets classés à la main.
    local itemsHead = K.Heading(card, ns.L("MENU_ITEMS_TITLE"))
    itemsHead:SetPoint("TOPLEFT", IP, -(ACTIONS_END + 8))

    local box = ns.UI.Flat(card, "bg", "innerBorder")
    box:SetPoint("TOPLEFT", IP, -(ACTIONS_END + 30))
    box:SetPoint("BOTTOMRIGHT", -IP, IP + FIELD_H + 28)

    items = ns.UI.NewItemList(card, {
        getItems = ns.Assign.GetItems,
        onRemove = ns.Assign.Clear,
    })
    items.scroll:SetPoint("TOPLEFT", box, "TOPLEFT", 6, -6)
    items.scroll:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -28, 6)

    -- Ajout par ID.
    local addHead = K.Heading(card, ns.L("MENU_ADD_BY_ID"))
    addHead:SetPoint("BOTTOMLEFT", IP, IP + FIELD_H + 8)

    status = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    status:SetPoint("BOTTOMRIGHT", -IP, IP + FIELD_H + 8)
    status:SetTextColor(C.danger[1], C.danger[2], C.danger[3], 1)
    status:Hide()

    btnAddItem = K.Button(card, 118, FIELD_H, ns.L("MENU_ADD_ITEM"))
    btnAddItem:SetPoint("BOTTOMRIGHT", -IP, IP)
    btnAddItem:SetScript("OnClick", AddItem)

    idBox = ns.UI.EditBox(card, FIELD_H, 9)
    idBox:SetNumeric(true)
    idBox:SetPoint("BOTTOMLEFT", IP, IP)
    idBox:SetPoint("BOTTOMRIGHT", btnAddItem, "BOTTOMLEFT", -6, 0)
    idBox:SetScript("OnEnterPressed", AddItem)
    idBox:SetScript("OnTextChanged", function() status:Hide() end)
    K.Placeholder(idBox, ns.L("MENU_ID_PLACEHOLDER"))
end

local function Build(p)
    page = p
    BuildLeft()
    BuildRight()

    page:SetScript("OnShow", Refresh)
    page:SetScript("OnHide", function()
        ns.UI.FilterEditor.Hide()
        ns.UI.ShareDialog.Hide()
    end)
    for _, ev in ipairs({ "CATEGORIES_CHANGED", "ASSIGN_CHANGED", "INVENTORY_CHANGED" }) do
        ns.On(ev, function()
            if page:IsVisible() then Refresh() end
        end)
    end
    Refresh()
end

ns.UI.RegisterOptionsPage({
    id = "categories", order = 2, labelKey = "MENU_TITLE",
    height = PAGE_H, build = Build,
})
