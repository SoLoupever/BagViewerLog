local addonName, ns = ...

-- Thèmes adaptatifs : reprennent les couleurs d'une interface installée (ElvUI,
-- EllesmereUI). Le thème n'est proposé que si cette interface répond.
-- ns.UI.RegisterHostTheme({ id, order, labelKey,
--     read = function() -> bg, border, accent ({r,g,b}) ou nil si indisponible,
--       puis extra (optionnel) = { key, colors, backdrop, tint, font, header, flatClose,
--       scrollbar } : le style propre à l'interface })
-- renvoie Update() : à appeler quand l'interface change ses couleurs.

local WHITE = { 1, 1, 1 }

local BACKDROP = {
    bgFile   = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    edgeSize = 1,
}

local function Mix(a, b, t)
    return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t }
end

local function Alpha(c, a)
    return { c[1], c[2], c[3], a }
end

-- Palette complète déduite de trois couleurs ; les clés absentes gardent leur
-- valeur d'origine (texte, danger...).
local function Palette(bg, border, accent)
    local inner = Mix(bg, WHITE, 0.04)
    local light = Mix(accent, WHITE, 0.4)
    return {
        bg = bg, border = border,
        inner = inner, innerBorder = border,
        heading = accent, accent = accent, accentDim = Mix(bg, accent, 0.35),
        accentBg = Mix(bg, accent, 0.25), accentLight = light,
        textDim = { 0.65, 0.65, 0.65 }, count = light, gold = accent,
        btnBg = inner, btnBorder = border, btnText = WHITE,
        btnHoverBg = Mix(bg, accent, 0.15), btnHoverBorder = accent,
        primary = Mix(bg, accent, 0.5), primaryHover = Mix(bg, accent, 0.65),
    }
end

local function IsColor(c)
    return type(c) == "table" and type(c[1]) == "number"
        and type(c[2]) == "number" and type(c[3]) == "number"
end

function ns.UI.RegisterHostTheme(host)
    local def = {
        id = host.id, order = host.order, labelKey = host.labelKey,
        backdrop = BACKDROP, available = false,
    }
    local last = host.id

    local function Update()
        local bg, border, accent, extra = host.read()
        extra = extra or {}
        local ok = IsColor(bg) and IsColor(border) and IsColor(accent)
        local key = host.id
        if ok then
            key = ("%s:%.3f,%.3f,%.3f:%.3f,%.3f,%.3f:%.3f,%.3f,%.3f"):format(host.id,
                bg[1], bg[2], bg[3], border[1], border[2], border[3],
                accent[1], accent[2], accent[3]) .. (extra.key or "")
        end
        if ok == def.available and key == last then return end
        last = key
        def.available, def.key = ok, key
        if ok then
            -- Copies : les tables de l'hôte peuvent changer sans prévenir.
            bg, border, accent = Alpha(bg), Alpha(border), Alpha(accent)
            def.colors = Palette(bg, border, accent)
            def.bg, def.border, def.accent = bg, border, accent
            def.scrollbar = {
                track = Alpha(accent, 0.12),
                thumb = Alpha(accent, 0.65),
                hover = Alpha(accent, 0.90),
                down  = Alpha(def.colors.accentLight, 1),
            }
            for name, c in pairs(extra.colors or {}) do def.colors[name] = c end
            def.scrollbar = extra.scrollbar or def.scrollbar
            def.backdrop = extra.backdrop or BACKDROP
            def.tint, def.font = extra.tint, extra.font
            def.header, def.flatClose = extra.header, extra.flatClose
        end
        ns.UI.ThemeUpdated()
    end

    ns.UI.RegisterTheme(def)

    -- L'hôte peut finir de s'initialiser après nous : relu à l'entrée en jeu.
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_LOGIN")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:SetScript("OnEvent", Update)

    return Update
end
