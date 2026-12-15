local addonName, ns = ...

-- Liste réordonnable des catégories : flèches et glisser-déposer.
-- Une ligne ne se déplace que parmi ses frères (même parent).
-- ns.UI.NewCategoryList(parent, cfg)
-- cfg = { width, height, onSelect(id), onMove(id, dir), onDrop(id, targetID, after),
--         getCount(id) }.

local C = ns.UI.Colors

local ROW_H, STEP, INDENT = 26, 28, 16
local EDGE, SCROLL_SPEED = 14, 8   -- défilement auto près des bords
local ARROW = "housing-floor-arrow-%s-default"

-- Recherche : minuscules, sans accents.
local FOLD = {
    { "é", "e" }, { "è", "e" }, { "ê", "e" }, { "ë", "e" }, { "É", "e" }, { "È", "e" }, { "Ê", "e" },
    { "à", "a" }, { "â", "a" }, { "ä", "a" }, { "À", "a" }, { "Â", "a" },
    { "î", "i" }, { "ï", "i" }, { "Î", "i" }, { "ô", "o" }, { "ö", "o" }, { "Ô", "o" },
    { "ù", "u" }, { "û", "u" }, { "ü", "u" }, { "Ù", "u" }, { "Û", "u" }, { "ç", "c" }, { "Ç", "c" },
}

local function Fold(s)
    for i = 1, #FOLD do s = s:gsub(FOLD[i][1], FOLD[i][2]) end
    return s:lower()
end

-- Poignée de glisser : deux colonnes de trois points.
local function Grip(row)
    for col = 0, 1 do
        for line = 0, 2 do
            local t = row:CreateTexture(nil, "ARTWORK")
            t:SetSize(2, 2)
            t:SetPoint("LEFT", 9 + col * 4, (1 - line) * 4)
            t:SetColorTexture(C.textDim[1], C.textDim[2], C.textDim[3], 1)
        end
    end
end

local function ArrowButton(row, up)
    local b = ns.UI.Flat(row, "inner", "innerBorder", "Button")
    b:SetSize(22, 22)
    b.tex = b:CreateTexture(nil, "OVERLAY")
    b.tex:SetSize(14, 14)
    b.tex:SetPoint("CENTER")
    b.tex:SetAtlas(ARROW:format(up and "up" or "down"))
    b.dir = up and -1 or 1
    b.tipKey = up and "MENU_MOVE_UP" or "MENU_MOVE_DOWN"
    b:HookScript("OnEnter", function(s)
        if s:IsEnabled() then s:SetBackdropBorderColor(C.btnHoverBorder[1], C.btnHoverBorder[2], C.btnHoverBorder[3], 1) end
    end)
    b:HookScript("OnLeave", function(s)
        s:SetBackdropBorderColor(C.innerBorder[1], C.innerBorder[2], C.innerBorder[3], 1)
    end)
    return b
end

local function SetArrowEnabled(b, on)
    b:SetEnabled(on)
    b.tex:SetDesaturated(not on)
    b.tex:SetAlpha(on and 1 or 0.35)
end

function ns.UI.NewCategoryList(parent, cfg)
    local L = {}

    local scroll = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    scroll:SetSize(cfg.width, cfg.height)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(cfg.width, 1)
    scroll:SetScrollChild(content)
    L.scroll = scroll

    local rows, nRows = {}, 0
    local selected
    local drag, ghost
    local query = ""   -- recherche en cours (repliée) ; vide = liste complète

    local empty = scroll:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    empty:SetPoint("TOP", scroll, "TOP", 0, -12)
    empty:SetTextColor(C.textDim[1], C.textDim[2], C.textDim[3], 1)
    empty:SetText(ns.L("MENU_SEARCH_NONE"))
    empty:Hide()

    local indicator = content:CreateTexture(nil, "OVERLAY")
    indicator:SetHeight(2)
    indicator:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 1)
    indicator:Hide()

    -- ── Glisser-déposer ───────────────────────────────────────────
    -- Première et dernière ligne du groupe d'une racine.
    local function GroupRange(rootID)
        local first
        for i = 1, nRows do
            if rows[i].id == rootID then first = i break end
        end
        local last = first
        while rows[last + 1] and rows[last + 1].parentID == rootID do last = last + 1 end
        return first, last
    end

    local function UpdateTarget(y)
        local idx = math.min(math.max(math.floor(y / STEP) + 1, 1), nRows)
        local row = rows[idx]
        local frac = (y - (idx - 1) * STEP) / STEP
        local tid, after, line

        if drag.parent then
            if row.parentID == drag.parent and row.id ~= drag.id then
                tid, after = row.id, frac > 0.5
                line = (after and idx or idx - 1) * STEP
            end
        else
            local rootID = row.parentID or row.id
            if rootID ~= drag.id then
                local first, last = GroupRange(rootID)
                tid = rootID
                after = row.parentID ~= nil or frac > 0.5
                line = (after and last or first - 1) * STEP
            end
        end

        drag.target, drag.after = tid, after
        if tid then
            indicator:ClearAllPoints()
            indicator:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -line + 1)
            indicator:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, -line + 1)
            indicator:Show()
        else
            indicator:Hide()
        end
    end

    local function OnDragUpdate()
        local cx, cy = GetCursorPosition()
        local top = content:GetTop()
        if not top then return end
        local es = content:GetEffectiveScale()
        local cursorY = cy / es

        local ps = UIParent:GetEffectiveScale()
        ghost:ClearAllPoints()
        ghost:SetPoint("LEFT", UIParent, "BOTTOMLEFT", cx / ps + 12, cy / ps)

        local sTop, sBottom = scroll:GetTop(), scroll:GetBottom()
        local pos = scroll:GetVerticalScroll()
        if sTop and cursorY > sTop - EDGE then
            scroll:SetVerticalScroll(math.max(0, pos - SCROLL_SPEED))
        elseif sBottom and cursorY < sBottom + EDGE then
            scroll:SetVerticalScroll(math.min(scroll:GetVerticalScrollRange(), pos + SCROLL_SPEED))
        end

        UpdateTarget(top - cursorY)
    end

    local function StopDrag(drop)
        if not drag then return end
        content:SetScript("OnUpdate", nil)
        ghost:Hide()
        indicator:Hide()
        drag.row:SetAlpha(1)
        local d = drag
        drag = nil
        if drop and d.target then cfg.onDrop(d.id, d.target, d.after) end
    end

    local function StartDrag(row)
        if query ~= "" then return end   -- ordre figé pendant une recherche
        if not ghost then
            ghost = ns.UI.Flat(UIParent, "inner", "border")
            ghost:SetFrameStrata("TOOLTIP")
            ghost:SetSize(170, ROW_H - 4)
            ghost.label = ghost:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            ghost.label:SetPoint("LEFT", 8, 0)
        end
        drag = { row = row, id = row.id, parent = row.parentID }
        ghost.label:SetText(row.label:GetText())
        ghost:Show()
        row:SetAlpha(0.4)
        content:SetScript("OnUpdate", OnDragUpdate)
    end

    scroll:SetScript("OnHide", function() StopDrag(false) end)

    -- ── Lignes ────────────────────────────────────────────────────
    local function CreateRow()
        local r = ns.UI.Flat(content, "inner", "innerBorder", "Button")
        r:SetHeight(ROW_H)
        r:RegisterForClicks("LeftButtonUp")
        r:RegisterForDrag("LeftButton")

        Grip(r)

        r.down = ArrowButton(r, false)
        r.down:SetPoint("RIGHT", -6, 0)
        r.up = ArrowButton(r, true)
        r.up:SetPoint("RIGHT", r.down, "LEFT", -4, 0)

        r.count = ns.UI.OptionsKit.Pill(r)
        r.count:SetPoint("RIGHT", r.up, "LEFT", -8, 0)

        r.label = r:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        r.label:SetPoint("LEFT", 26, 0)
        r.label:SetPoint("RIGHT", r.count, "LEFT", -6, 0)
        r.label:SetJustifyH("LEFT")
        r.label:SetWordWrap(false)
        r.label:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
        for _, b in ipairs({ r.up, r.down }) do
            b:SetScript("OnClick", function(s) cfg.onMove(s:GetParent().id, s.dir) end)
            b:SetScript("OnEnter", function(s)
                GameTooltip:SetOwner(s, "ANCHOR_TOP")
                GameTooltip:AddLine(ns.L(s.tipKey), 1, 1, 1)
                GameTooltip:Show()
            end)
            b:SetScript("OnLeave", GameTooltip_Hide)
        end

        r:SetScript("OnClick", function(s) cfg.onSelect(s.id) end)
        r:SetScript("OnDragStart", StartDrag)
        r:SetScript("OnDragStop", function() StopDrag(true) end)
        return r
    end

    local function SetRow(def, indent, parentID, canUp, canDown)
        nRows = nRows + 1
        local r = rows[nRows]
        if not r then
            r = CreateRow()
            rows[nRows] = r
        end
        r.id, r.parentID = def.id, parentID
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", content, "TOPLEFT", indent, -(nRows - 1) * STEP)
        r:SetWidth(cfg.width - indent)
        r.label:SetText(ns.GetCategoryLabel(def))
        r.count:SetText(cfg.getCount(def.id))
        local sel = def.id == selected
        local bg = sel and C.accentBg or C.inner
        local bd = sel and C.accent or C.innerBorder
        r:SetBackdropColor(bg[1], bg[2], bg[3], 1)
        r:SetBackdropBorderColor(bd[1], bd[2], bd[3], 1)
        SetArrowEnabled(r.up, canUp)
        SetArrowEnabled(r.down, canDown)
        r:Show()
    end

    -- Catégories assignables d'un groupe, avec leurs enfants.
    local function Matches(def)
        return Fold(ns.GetCategoryLabel(def)):find(query, 1, true) ~= nil
    end

    -- forced : le parent correspond, ses enfants s'affichent tous.
    local function AddGroup(defs, indent, parentID, forced)
        local filtering = query ~= ""
        local total = 0
        for i = 1, #defs do
            if not defs[i].noAssign then total = total + 1 end
        end
        local idx = 0
        for i = 1, #defs do
            local def = defs[i]
            if not def.noAssign then
                idx = idx + 1
                local kids = not parentID and ns.GetChildren(def.id) or nil
                local own = not filtering or forced or Matches(def)
                local show = own
                if not show and kids then
                    for _, kid in ipairs(kids) do
                        if not kid.noAssign and Matches(kid) then show = true break end
                    end
                end
                if show then
                    SetRow(def, indent, parentID, not filtering and idx > 1, not filtering and idx < total)
                    if kids then AddGroup(kids, INDENT, def.id, own) end
                end
            end
        end
    end

    function L.Refresh(sel)
        selected = sel
        nRows = 0
        AddGroup(ns.GetTopCategories(), 0, nil, false)
        for i = nRows + 1, #rows do rows[i]:Hide() end
        content:SetHeight(math.max(1, nRows * STEP))
        empty:SetShown(nRows == 0)
    end

    -- Filtre la liste sur le texte saisi.
    function L.SetQuery(text)
        query = Fold(strtrim(text or ""))
        L.Refresh(selected)
        scroll:SetVerticalScroll(0)
    end

    return L
end
