local addonName, ns = ...

-- En-têtes de catégorie (réutilisés). Clic = replier / déplier.
-- Sous-catégories : simple libellé (sans flèche, ligne ni compteur).
-- Flèche : atlas du Housing (common-icon-backarrow), tournée selon l'état.
-- Clic droit / infobulle : seulement si S.SetContext(onClick, onTip) est posé et
-- si l'en-tête ou le libellé reçoit un ctx (valeur opaque rendue aux rappels).
-- Une instance par cadre (sac, banque) : ns.UI.NewSections().

local C = ns.UI.Colors

local SECTION_H = 18   -- défaut ; SetHeight le change
local ARROW_ATLAS = "common-icon-backarrow"
local ROT_EXPANDED, ROT_COLLAPSED = math.pi / 2, math.pi   -- bas, droite

local function Click(s, button)
    if button == "RightButton" then
        if s.ctx and s.onContext then s.onContext(s.ctx) end
    elseif s.mode == "header" then
        s.onToggle(s.id)
    end
end

local function Create(parent, height)
    local h = CreateFrame("Button", nil, parent)
    h:SetHeight(height)

    h.arrow = h:CreateTexture(nil, "ARTWORK")
    h.arrow:SetSize(14, 14)
    h.arrow:SetAtlas(ARROW_ATLAS)
    ns.UI.Tint(h.arrow, "SetVertexColor", "heading")

    h.label = ns.UI.Font(h:CreateFontString(nil, "OVERLAY", "GameFontNormal"))
    h.label:SetWordWrap(false)
    h.label:SetPoint("LEFT", h.arrow, "RIGHT", 6, 0)
    ns.UI.Tint(h.label, "SetTextColor", "heading")

    h.count = ns.UI.Font(h:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"))
    h.count:SetPoint("LEFT", h.label, "RIGHT", 6, 0)
    ns.UI.Tint(h.count, "SetTextColor", "count")

    h.line = h:CreateTexture(nil, "ARTWORK")
    h.line:SetHeight(1)
    h.line:SetPoint("BOTTOMRIGHT", 0, 0)
    ns.UI.Tint(h.line, "SetColorTexture", "accentDim", 0.8)

    h:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    h:SetScript("OnClick", Click)
    h:SetScript("OnEnter", function(s)
        s.arrow:SetVertexColor(1, 1, 1)
        if s.ctx and s.onTip then s.onTip(s, s.ctx) end
    end)
    h:SetScript("OnLeave", function(s)
        s.arrow:SetVertexColor(C.heading[1], C.heading[2], C.heading[3])
        if GameTooltip:GetOwner() == s then GameTooltip:Hide() end
    end)

    return h
end

function ns.UI.NewSections()
    local S = {}
    local pool, used = {}, 0
    local sectionH = SECTION_H
    local onContext, onTip

    -- Rappels du clic droit et de l'infobulle, appelés avec le ctx de l'élément.
    function S.SetContext(click, tip)
        onContext, onTip = click, tip
    end

    -- Hauteur des en-têtes et libellés (profil de dimensions).
    function S.SetHeight(height)
        if height == sectionH then return end
        sectionH = height
        for i = 1, #pool do pool[i]:SetHeight(height) end
    end

    function S.Reset()
        for i = 1, used do pool[i]:Hide() end
        used = 0
    end

    local function Take(parent)
        used = used + 1
        local h = pool[used]
        if not h then
            h = Create(parent, sectionH)
            pool[used] = h
        end
        return h
    end

    local function Place(h, parent, y)
        h:ClearAllPoints()
        h:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -y)
        h:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, -y)
        h:Show()
    end

    -- Place l'en-tête à la hauteur y (px sous le haut de parent).
    -- count : nombre ou texte. onToggle(id) au clic. ctx : clic droit (optionnel).
    -- Mise en forme et textes réécrits seulement s'ils changent.
    function S.Acquire(parent, y, id, text, count, collapsed, onToggle, ctx)
        local h = Take(parent)
        h.id, h.onToggle = id, onToggle
        h.ctx, h.onContext, h.onTip = ctx, onContext, onTip
        if h.mode ~= "header" then
            h.mode, h.text, h.countText, h.collapsed = "header", nil, nil, nil
            h.arrow:ClearAllPoints()
            h.arrow:SetPoint("LEFT", h, "LEFT", 0, 0)
            h.arrow:Show()
            h.line:ClearAllPoints()
            h.line:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 0, 0)
            h.line:SetPoint("BOTTOMRIGHT", h, "BOTTOMRIGHT", 0, 0)
            h.line:Show()
            h.count:Show()
            h.label:ClearAllPoints()
            h.label:SetPoint("LEFT", h.arrow, "RIGHT", 6, 0)
            h.label:SetFontObject("GameFontNormal")
            ns.UI.Font(h.label)
            h.label:SetWidth(0)
            h.mouse = true
            h:EnableMouse(true)
        end
        collapsed = collapsed and true or false
        if h.collapsed ~= collapsed then
            h.collapsed = collapsed
            h.arrow:SetRotation(collapsed and ROT_COLLAPSED or ROT_EXPANDED)
        end
        if h.text ~= text then
            h.text = text
            h.label:SetText(text)
        end
        if h.countText ~= count then
            h.countText = count
            h.count:SetText("(" .. count .. ")")
        end
        Place(h, parent, y)
        return h
    end

    -- Libellé de bloc : texte seul, cliquable (droit) seulement avec un ctx.
    -- h.textW = largeur du texte ; l'appelant le positionne (SetPoint) et fixe
    -- sa largeur (SetLabelWidth).
    function S.AcquireLabel(parent, text, ctx)
        local h = Take(parent)
        h.ctx, h.onContext, h.onTip = ctx, onContext, onTip
        if h.mode ~= "label" or h.text ~= text then
            h.mode, h.text = "label", text
            h.arrow:Hide()
            h.line:Hide()
            h.count:Hide()
            h.label:ClearAllPoints()
            h.label:SetPoint("LEFT", h, "LEFT", 0, 0)
            h.label:SetFontObject("GameFontNormalSmall")
            ns.UI.Font(h.label)
            h.label:SetWidth(0)
            h.label:SetText(text)
            h.textW = h.label:GetStringWidth()
        end
        local mouse = ctx ~= nil and onContext ~= nil
        if h.mouse ~= mouse then
            h.mouse = mouse
            h:EnableMouse(mouse)
        end
        h:SetSize(h.textW + 2, sectionH)
        h:ClearAllPoints()
        h:Show()
        return h
    end

    -- Largeur du bloc : un libellé plus long est tronqué.
    function S.SetLabelWidth(h, w)
        h:SetWidth(w)
        h.label:SetWidth(w)
    end

    return S
end
