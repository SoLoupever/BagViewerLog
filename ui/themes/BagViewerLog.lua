local addonName, ns = ...

-- Thème BagViewerLog : fond uni, liseré doré, défilement bleu ciel.

local C = ns.UI.DefaultColors

ns.UI.RegisterTheme({
    id = "bagviewerlog", order = 1, labelKey = "THEME_BAGVIEWERLOG",
    backdrop = {
        bgFile   = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 2,
    },
    bg = C.bg, border = C.border, accent = C.accent,
    scrollbar = {
        track = { C.sky[1], C.sky[2], C.sky[3], 0.12 },
        thumb = { C.sky[1], C.sky[2], C.sky[3], 0.65 },
        hover = { C.sky[1], C.sky[2], C.sky[3], 0.90 },
        down  = { 0.75, 0.91, 1.00, 1.00 },
    },
})
