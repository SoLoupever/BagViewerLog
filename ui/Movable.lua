local addonName, ns = ...

-- Fenêtres déplaçables par une poignée (bandeau du haut) avec position mémorisée.
-- ns.UI.Movable.Attach(frame, key, point, defX, defY, handleH) : ancre le cadre
-- par le coin `point` (la hauteur variable croît à partir de ce coin) et renvoie
-- la poignée, de hauteur handleH (défaut 40). Réglage "positions".

ns.UI.Movable = {}

local function Store()
    return ns.Settings.Table("positions")
end

local function Place(frame, point, x, y)
    frame:ClearAllPoints()
    frame:SetPoint(point, UIParent, point, x, y)
end

-- Décalage du coin `point` par rapport à celui de UIParent, dans l'échelle du cadre.
local function Offset(frame, point)
    local s = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local x, y
    if point:find("LEFT") then x = frame:GetLeft() * s - UIParent:GetLeft()
    else x = frame:GetRight() * s - UIParent:GetRight() end
    if point:find("BOTTOM") then y = frame:GetBottom() * s - UIParent:GetBottom()
    else y = frame:GetTop() * s - UIParent:GetTop() end
    return x / s, y / s
end

local HANDLE_H = 40
local meta = setmetatable({}, { __mode = "k" })   -- frame -> { key, point }

-- Mémorise la position actuelle (après un redimensionnement, par exemple).
function ns.UI.Movable.Save(frame)
    local m = meta[frame]
    if not m then return end
    local nx, ny = Offset(frame, m.point)
    Store()[m.key] = { x = nx, y = ny }
    Place(frame, m.point, nx, ny)
end

function ns.UI.Movable.Attach(frame, key, point, defX, defY, handleH)
    local pos = Store()[key]
    local x = type(pos) == "table" and tonumber(pos.x) or defX or 0
    local y = type(pos) == "table" and tonumber(pos.y) or defY or 0
    Place(frame, point, x, y)
    meta[frame] = { key = key, point = point }

    frame:SetMovable(true)
    frame:SetClampedToScreen(true)

    -- Créée avant les autres enfants : leurs boutons restent au-dessus.
    local handle = CreateFrame("Frame", nil, frame)
    handle:SetPoint("TOPLEFT")
    handle:SetPoint("TOPRIGHT")
    handle:SetHeight(handleH or HANDLE_H)
    handle:EnableMouse(true)
    handle:RegisterForDrag("LeftButton")

    local moving = false

    local function Stop()
        if not moving then return end
        moving = false
        frame:StopMovingOrSizing()
        ns.UI.Movable.Save(frame)
    end

    handle:SetScript("OnDragStart", function()
        -- Objet au curseur : le glisser appartient au dépôt, pas au cadre.
        if InCombatLockdown() or GetCursorInfo() then return end
        moving = true
        frame:StartMoving()
    end)
    handle:SetScript("OnDragStop", Stop)
    frame:HookScript("OnHide", Stop)
    return handle
end
