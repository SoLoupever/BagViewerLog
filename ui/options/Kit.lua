local addonName, ns = ...

-- Composants communs du menu Paramètres : titres, boutons, interrupteur,
-- pastille, champ avec texte indicatif.

local C = ns.UI.Colors

local K = {}
ns.UI.OptionsKit = K

local STYLES = {
    normal  = { bg = C.inner,   border = C.innerBorder,  hBg = C.btnHoverBg,  hBorder = C.btnHoverBorder, text = C.text },
    primary = { bg = C.primary, border = C.primary,      hBg = C.primaryHover, hBorder = C.primaryHover,  text = C.text },
    danger  = { bg = C.inner,   border = C.dangerBorder, hBg = C.btnHoverBg,  hBorder = C.danger,         text = C.danger },
}

local function Color(f, setter, c)
    f[setter](f, c[1], c[2], c[3], c[4] or 1)
end

-- style : "normal" (défaut) | "primary" | "danger".
function K.Button(parent, w, h, text, style)
    local s = STYLES[style or "normal"]
    local b = ns.UI.Button(parent, w, h, text)
    b.label:SetTextColor(s.text[1], s.text[2], s.text[3], 1)
    local function Paint(hover)
        hover = hover and b:IsEnabled()
        Color(b, "SetBackdropColor", hover and s.hBg or s.bg)
        Color(b, "SetBackdropBorderColor", hover and s.hBorder or s.border)
    end
    b:SetScript("OnEnter", function() Paint(true) end)
    b:SetScript("OnLeave", function() Paint(false) end)
    Paint(false)
    return b
end

-- Titre de section doré (big : grande police).
function K.Heading(parent, text, big)
    local fs = parent:CreateFontString(nil, "OVERLAY", big and "GameFontNormalLarge" or "GameFontNormal")
    fs:SetJustifyH("LEFT")
    fs:SetTextColor(C.gold[1], C.gold[2], C.gold[3], 1)
    fs:SetText(text)
    return fs
end

-- Texte d'aide atténué, retour à la ligne.
function K.Desc(parent, text)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetJustifyH("LEFT")
    fs:SetJustifyV("TOP")
    fs:SetTextColor(C.textDim[1], C.textDim[2], C.textDim[3], 1)
    fs:SetText(text)
    return fs
end

-- Interrupteur ; t:SetOn(bool) met à jour l'affichage seulement.
function K.Toggle(parent, onClick)
    local t = ns.UI.Flat(parent, "inner", "innerBorder", "Button")
    t:SetSize(46, 24)
    t.knob = t:CreateTexture(nil, "OVERLAY")
    t.knob:SetSize(16, 16)
    t.knob:SetColorTexture(1, 1, 1, 1)

    function t:SetOn(on)
        self.on = on
        Color(self, "SetBackdropColor", on and C.accentBg or C.inner)
        Color(self, "SetBackdropBorderColor", on and C.accent or C.innerBorder)
        self.knob:ClearAllPoints()
        self.knob:SetPoint(on and "RIGHT" or "LEFT", on and -4 or 4, 0)
    end

    t:SetScript("OnClick", onClick)
    t:SetOn(false)
    return t
end

-- Pastille : p:SetText(texte) ajuste la largeur. accent : variante violette.
function K.Pill(parent, accent)
    local p = ns.UI.Flat(parent, accent and "accentBg" or "bg", accent and "accentBg" or "innerBorder")
    p:SetHeight(18)
    p.text = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    p.text:SetPoint("CENTER")
    local tc = accent and C.accentLight or C.text
    p.text:SetTextColor(tc[1], tc[2], tc[3], 1)

    function p:SetText(text)
        self.text:SetText(text)
        self:SetWidth(math.max(22, math.ceil(self.text:GetStringWidth()) + 14))
    end
    return p
end

-- Texte indicatif d'un champ vide. À appeler après les SetScript du champ.
function K.Placeholder(box, text)
    local fs = box:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    fs:SetPoint("LEFT", 8, 0)
    fs:SetTextColor(C.textDim[1], C.textDim[2], C.textDim[3], 1)
    fs:SetText(text)
    box:HookScript("OnTextChanged", function(s) fs:SetShown(s:GetText() == "") end)
    fs:SetShown(box:GetText() == "")
    return fs
end
