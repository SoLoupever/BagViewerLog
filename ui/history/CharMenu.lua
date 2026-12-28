local addonName, ns = ...

-- Choix du personnage : fenêtre avec recherche (nom ou serveur) et liste groupée
-- par serveur. HISTORY_PICK_CHAR(ancre, vue) : le choix devient le personnage
-- consulté ; si une vue est donnée, la fenêtre d'historique s'ouvre dessus.
-- Entrée : premier résultat. Se ferme au clic à côté ou avec Échap.

local C = ns.UI.Colors

local W, ROW_H, PAD, MAX_ROWS = 240, 20, 8, 14
local BOX_H, BAR_W = 26, 18
local LIST_W = W - PAD * 2

local frame, catcher, box, hint, scroll, content, emptyText
local rows, chars, shown = {}, {}, {}
local anchor, openView
local hooked = {}   -- ancres dont la fermeture ferme la liste

local function Pick(c)
    local view = openView
    frame:Hide()
    ns.History.SetChar(c.name, c.realm)
    if view then ns.Fire("HISTORY_OPEN", view) end
end

local function Row(i)
    local r = rows[i]
    if r then return r end
    r = CreateFrame("Button", nil, content)
    r:SetHeight(ROW_H)
    r:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -(i - 1) * ROW_H)
    r:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, -(i - 1) * ROW_H)

    r.hl = r:CreateTexture(nil, "HIGHLIGHT")
    r.hl:SetAllPoints()
    r.hl:SetColorTexture(1, 1, 1, 0.08)

    r.check = r:CreateTexture(nil, "ARTWORK")
    r.check:SetSize(16, 16)
    r.check:SetPoint("LEFT", 0, 0)
    r.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")

    r.text = ns.UI.Font(r:CreateFontString(nil, "OVERLAY", "GameFontHighlight"))
    r.text:SetPoint("RIGHT", -2, 0)
    r.text:SetJustifyH("LEFT")
    r.text:SetWordWrap(false)

    r:SetScript("OnClick", function(s)
        if s.char then Pick(s.char) end
    end)
    rows[i] = r
    return r
end

-- Ligne i : titre de serveur (c = nil) ou personnage.
local function SetRow(i, c, text, current)
    local r = Row(i)
    r.char = c
    r.text:SetPoint("LEFT", r, "LEFT", c and 20 or 2, 0)
    r.text:SetText(text)
    local color = c and RAID_CLASS_COLORS[c.class]
    if color then
        r.text:SetTextColor(color.r, color.g, color.b, 1)
    elseif c then
        r.text:SetTextColor(1, 1, 1, 1)
    else
        r.text:SetTextColor(C.accent[1], C.accent[2], C.accent[3], 1)
    end
    r.check:SetShown(current and true or false)
    r:EnableMouse(c ~= nil)
    r:Show()
end

local function Filter()
    local query = ns.Search.Fold(strtrim(box:GetText()))
    local curName, curRealm = ns.History.GetChar()
    local n, lastRealm = 0, nil
    wipe(shown)
    for _, c in ipairs(chars) do
        if query == "" or c.key:find(query, 1, true) then
            if c.realm ~= lastRealm then
                lastRealm = c.realm
                n = n + 1
                SetRow(n, nil, c.realm)
            end
            n = n + 1
            shown[#shown + 1] = c
            SetRow(n, c, c.name, c.name == curName and c.realm == curRealm)
        end
    end
    for i = n + 1, #rows do rows[i]:Hide() end

    hint:SetShown(box:GetText() == "")
    emptyText:SetShown(n == 0)
    content:SetHeight(math.max(n * ROW_H, 1))
    local g = ns.UI.ScrollGutter(scroll, n > MAX_ROWS, BAR_W, PAD, PAD)
    content:SetWidth(LIST_W - g)
    scroll:SetVerticalScroll(0)
    frame:SetHeight(PAD * 3 + BOX_H + math.max(math.min(n, MAX_ROWS), 1) * ROW_H)
end

local function Build()
    catcher = CreateFrame("Button", nil, UIParent)
    catcher:SetAllPoints(UIParent)
    catcher:SetFrameStrata("FULLSCREEN")
    catcher:RegisterForClicks("AnyUp")
    catcher:Hide()

    frame = ns.UI.Flat(UIParent, "bg", "border")
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:SetWidth(W)
    frame:Hide()

    box = ns.UI.EditBox(frame, BOX_H, 40)
    box:SetPoint("TOPLEFT", PAD, -PAD)
    box:SetPoint("TOPRIGHT", -PAD, -PAD)

    hint = ns.UI.Font(box:CreateFontString(nil, "OVERLAY", "GameFontDisable"))
    hint:SetPoint("LEFT", 8, 0)
    hint:SetText(ns.L("CHAR_SEARCH_PLACEHOLDER"))

    scroll = ns.UI.ScrollFrame(frame)
    scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -(PAD * 2 + BOX_H))
    scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PAD, PAD)

    content = CreateFrame("Frame", nil, scroll)
    content:SetSize(LIST_W, 1)
    scroll:SetScrollChild(content)

    emptyText = ns.UI.Font(frame:CreateFontString(nil, "OVERLAY", "GameFontDisable"))
    emptyText:SetPoint("BOTTOM", 0, PAD + 4)
    emptyText:SetText(ns.L("CHAR_SEARCH_NONE"))

    box:SetScript("OnTextChanged", Filter)
    box:SetScript("OnEscapePressed", function() frame:Hide() end)
    box:SetScript("OnEnterPressed", function()
        if shown[1] then Pick(shown[1]) end
    end)

    catcher:SetScript("OnClick", function() frame:Hide() end)
    frame:SetScript("OnShow", function() catcher:Show() end)
    frame:SetScript("OnHide", function()
        catcher:Hide()
        box:ClearFocus()
    end)
end

ns.On("HISTORY_PICK_CHAR", function(button, view)
    if not frame then Build() end
    anchor, openView = button, view
    if not hooked[anchor] then
        hooked[anchor] = true
        anchor:HookScript("OnHide", function(s)
            if s == anchor then frame:Hide() end
        end)
    end

    chars = ns.History.GetChars()
    for _, c in ipairs(chars) do c.key = ns.Search.Fold(c.name .. " " .. c.realm) end

    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -4)
    frame:Show()
    box:SetText("")
    Filter()
    box:SetFocus()
end)
