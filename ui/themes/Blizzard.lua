local addonName, ns = ...

-- Thème Blizzard : bordure de boîte de dialogue native, fond gris uni.

ns.UI.RegisterTheme({
    id = "blizzard", order = 2, labelKey = "THEME_BLIZZARD",
    backdrop = {
        bgFile   = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tileEdge = true, edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    },
    bg = { 0.2, 0.2, 0.2 }, border = { 1, 1, 1 }, accent = { 0.88, 0.72, 0.25 },
})
