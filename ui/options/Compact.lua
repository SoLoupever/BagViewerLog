local addonName, ns = ...

-- Option : sac compact.

local C = ns.UI.Colors

local COLS, ROWS, CELL, GAP = 4, 3, 8, 3

-- Aperçu : petite grille d'emplacements.
local function Preview(box)
    local w = COLS * CELL + (COLS - 1) * GAP
    local h = ROWS * CELL + (ROWS - 1) * GAP
    for row = 0, ROWS - 1 do
        for col = 0, COLS - 1 do
            local t = box:CreateTexture(nil, "ARTWORK")
            t:SetSize(CELL, CELL)
            t:SetPoint("CENTER", box, "CENTER",
                -w / 2 + CELL / 2 + col * (CELL + GAP),
                h / 2 - CELL / 2 - row * (CELL + GAP))
            t:SetColorTexture(C.accentBg[1], C.accentBg[2], C.accentBg[3], 1)
        end
    end
end

ns.UI.RegisterOption({
    id = "compact", order = 1,
    labelKey = "OPT_COMPACT", descKey = "OPT_COMPACT_DESC",
    preview = Preview,
    get = ns.Compact.IsEnabled,
    set = ns.Compact.Set,
})
