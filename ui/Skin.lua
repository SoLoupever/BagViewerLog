local addonName, ns = ...

-- Constructeurs plats (fond uni + liseré 1px) partagés par les widgets.

local C = ns.UI.Colors

local FLAT = {
    bgFile   = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    edgeSize = 1,
}

-- ── Suivi des couleurs ────────────────────────────────────────────
-- Tout ce qui est peint par Flat ou Tint est repeint quand la palette change.
local flats, tints = {}, {}

local function PaintFlat(f)
    local bg, bd = C[f.bvlBg], C[f.bvlBorder]
    f:SetBackdropColor(bg[1], bg[2], bg[3], bg[4])
    f:SetBackdropBorderColor(bd[1], bd[2], bd[3], bd[4])
end

-- Couleur fixe d'une région : obj[method](obj, r, g, b, alpha), key de ns.UI.Colors.
function ns.UI.Tint(obj, method, key, alpha)
    local c = C[key]
    alpha = alpha or 1
    obj[method](obj, c[1], c[2], c[3], alpha)
    local t = tints[obj]
    if not t then
        t = {}
        tints[obj] = t
    end
    t[method] = { key, alpha }
end

-- Police : celle du thème adaptatif, sinon celle d'origine. À appeler quand le
-- texte porte sa police d'origine (création, SetFontObject). La taille est gardée.
local texts, font = {}, nil   -- texte -> { chemin, taille, contour, changé }

local function PaintFont(fs, o)
    if font then
        fs:SetFont(font.path, o[2], font.flag)
        o.changed = true
    elseif o.changed then
        fs:SetFont(o[1], o[2], o[3])
        o.changed = false
    end
end

function ns.UI.Font(fs)
    local path, size, flag = fs:GetFont()
    if path then
        texts[fs] = { path, size, flag }
        PaintFont(fs, texts[fs])
    end
    return fs
end

-- f.bvlPaint(f), optionnel : couleurs liées à l'état (sélection, survol...).
local function Repaint()
    for obj, methods in pairs(tints) do
        for method, t in pairs(methods) do
            local c = C[t[1]]
            obj[method](obj, c[1], c[2], c[3], t[2])
        end
    end
    for i = 1, #flats do
        local f = flats[i]
        PaintFlat(f)
        if f.bvlPaint then f.bvlPaint(f) end
    end
end

-- Palette du thème actif : t.colors remplace les valeurs d'origine, sur place.
-- Ce fichier est chargé avant les autres abonnés, qui lisent donc la bonne palette.
local applied   -- clé du thème adaptatif appliqué ; nil = palette d'origine
function ns.UI.SyncPalette()
    local t = ns.UI.CurrentTheme()
    local key = t.colors and t.key or nil
    if key == applied then return end
    applied = key
    for name, d in pairs(ns.UI.DefaultColors) do
        if type(d) == "table" then
            local src, c = t.colors and t.colors[name] or d, C[name]
            c[1], c[2], c[3] = src[1], src[2], src[3]
        end
    end
    font = t.font
    for fs, o in pairs(texts) do PaintFont(fs, o) end
    Repaint()
end

ns.On("APPEARANCE_CHANGED", ns.UI.SyncPalette)

-- ── Constructeurs ─────────────────────────────────────────────────
-- bgKey / borderKey : clés de ns.UI.Colors.
function ns.UI.Flat(parent, bgKey, borderKey, frameType, template)
    local f = CreateFrame(frameType or "Frame", nil, parent,
        template and ("BackdropTemplate," .. template) or "BackdropTemplate")
    f:SetBackdrop(FLAT)
    f.bvlBg, f.bvlBorder = bgKey, borderKey
    flats[#flats + 1] = f
    PaintFlat(f)
    return f
end

function ns.UI.Button(parent, w, h, text, template)
    local b = ns.UI.Flat(parent, "btnBg", "btnBorder", "Button", template)
    b:SetSize(w, h)
    b.label = ns.UI.Font(b:CreateFontString(nil, "OVERLAY", "GameFontNormal"))
    b.label:SetPoint("CENTER")
    b.label:SetText(text or "")
    ns.UI.Tint(b.label, "SetTextColor", "btnText")
    b:SetScript("OnEnter", function(s)
        s:SetBackdropColor(C.btnHoverBg[1], C.btnHoverBg[2], C.btnHoverBg[3], C.btnHoverBg[4])
        s:SetBackdropBorderColor(C.btnHoverBorder[1], C.btnHoverBorder[2], C.btnHoverBorder[3], C.btnHoverBorder[4])
    end)
    b:SetScript("OnLeave", function(s)
        s:SetBackdropColor(C.btnBg[1], C.btnBg[2], C.btnBg[3], C.btnBg[4])
        s:SetBackdropBorderColor(C.btnBorder[1], C.btnBorder[2], C.btnBorder[3], C.btnBorder[4])
    end)
    return b
end

-- Bouton plat portant une icône de Assets/ (nom sans extension).
function ns.UI.IconButton(parent, size, icon)
    local b = ns.UI.Button(parent, size, size, "")
    local tex = b:CreateTexture(nil, "ARTWORK")
    tex:SetPoint("TOPLEFT", 3, -3)
    tex:SetPoint("BOTTOMRIGHT", -3, 3)
    tex:SetTexture("Interface\\AddOns\\" .. addonName .. "\\Assets\\" .. icon)
    b.icon = tex
    return b
end

-- Champ de saisie plat ; Entrée / Échap rendent le focus.
function ns.UI.EditBox(parent, height, maxLetters)
    local box = ns.UI.Flat(parent, "inner", "innerBorder", "EditBox")
    box:SetHeight(height)
    box:SetAutoFocus(false)
    box:SetFontObject("GameFontHighlight")
    ns.UI.Font(box)
    box:SetTextInsets(8, 8, 0, 0)
    box:SetMaxLetters(maxLetters)
    box:SetScript("OnEditFocusGained", function(s)
        s:SetBackdropBorderColor(C.btnHoverBorder[1], C.btnHoverBorder[2], C.btnHoverBorder[3], 1)
    end)
    box:SetScript("OnEditFocusLost", function(s)
        s:SetBackdropBorderColor(C.innerBorder[1], C.innerBorder[2], C.innerBorder[3], 1)
    end)
    box:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
    box:SetScript("OnEnterPressed", function(s) s:ClearFocus() end)
    return box
end
