local addonName, ns = ...

-- Palette du thème ViewerLog (Hybrid). Un thème adaptatif (ui/HostTheme.lua) en
-- remplace les valeurs sur place : lire ns.UI.Colors au moment de peindre.

ns.UI.Colors = {
    titleA = "ffab65d3", titleB = "ffffffff",

    bg          = { 0.02, 0.02, 0.03, 1 },
    border      = { 0.42, 0.35, 0.23, 1 },
    inner       = { 0.05, 0.05, 0.06, 1 },
    innerBorder = { 0.25, 0.22, 0.15, 1 },

    heading     = { 0.69, 0.38, 0.88 },   -- titres de fenêtre et de section
    accent      = { 0.69, 0.38, 0.88 },
    accentDim   = { 0.25, 0.22, 0.15 },

    text        = { 1.00, 1.00, 1.00 },
    textDim     = { 0.65, 0.62, 0.55 },
    count       = { 0.53, 0.81, 0.98 },
    sky         = { 0.53, 0.81, 0.98 },

    btnBg          = { 0.02, 0.02, 0.03, 1 },
    btnBorder      = { 0.42, 0.35, 0.23, 1 },
    btnText        = { 0.70, 0.88, 0.45 },
    btnHoverBg     = { 0.10, 0.09, 0.06, 1 },
    btnHoverBorder = { 0.62, 0.35, 0.86, 1 },

    accentBg    = { 0.18, 0.15, 0.30, 1 },
    accentLight = { 0.78, 0.65, 0.98 },
    gold        = { 0.96, 0.78, 0.30 },
    primary      = { 0.48, 0.30, 0.92, 1 },
    primaryHover = { 0.58, 0.40, 1.00, 1 },
    danger       = { 1.00, 0.50, 0.50 },
    dangerBorder = { 0.50, 0.22, 0.25, 1 },
}

-- Valeurs d'origine, jamais modifiées.
ns.UI.DefaultColors = {}
for key, c in pairs(ns.UI.Colors) do
    ns.UI.DefaultColors[key] = type(c) == "table" and { unpack(c) } or c
end
