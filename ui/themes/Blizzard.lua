local addonName, ns = ...

-- Thème Blizzard : bordure de boîte de dialogue native, fond gris uni, défilement doré.

local C = ns.UI.DefaultColors

ns.UI.RegisterTheme({
    id = "blizzard", order = 2, labelKey = "THEME_BLIZZARD",
    backdrop = {
        bgFile   = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tileEdge = true, edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    },
    bg = { 0.2, 0.2, 0.2 }, border = { 1, 1, 1 }, accent = { 0.88, 0.72, 0.25 },
    scrollbar = {
        track = { 0, 0, 0, 0.35 },
        thumb = { C.gold[1], C.gold[2], C.gold[3], 0.75 },
        hover = { C.gold[1], C.gold[2], C.gold[3], 1.00 },
        down  = { 1.00, 0.88, 0.50, 1.00 },
    },
})
