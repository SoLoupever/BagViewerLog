local addonName, ns = ...

-- Thème BagViewerLog : fond uni, liseré doré.

local C = ns.UI.Colors

ns.UI.RegisterTheme({
    id = "bagviewerlog", order = 1, labelKey = "THEME_BAGVIEWERLOG",
    backdrop = {
        bgFile   = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 2,
    },
    bg = C.bg, border = C.border, accent = C.accent,
})
