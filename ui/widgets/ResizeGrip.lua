local addonName, ns = ...

-- Poignée de redimensionnement partagée (sac, banque).
-- Largeur : nombre de colonnes de la grille ; hauteur : plafond avant défilement.
-- ns.UI.ResizeGrip.New(parent, cfg) : cfg = { frame = fn -> cadre,
--   metrics = fn -> { id, bodyX, scrollW, pad, slot, gap, fitCols, minHeight },
--   gutter = fn -> largeur occupée par la barre de défilement (0 si masquée),
--   descKey = clé de l'infobulle }.

local SIZE, H_STEP, MIN_H = 16, 20, 200
local TEX = "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-"

local function Clamp(v, lo, hi)
    return math.max(lo, math.min(hi, v))
end

ns.UI.ResizeGrip = {}

function ns.UI.ResizeGrip.New(parent, cfg)
    local g = CreateFrame("Frame", nil, parent)
    g:SetSize(SIZE, SIZE)
    g:EnableMouse(true)

    local up = g:CreateTexture(nil, "OVERLAY")
    up:SetAllPoints()
    up:SetTexture(TEX .. "Up")
    local hl = g:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetTexture(TEX .. "Highlight")

    local frame, m, k
    local startX, startY, startW, startH
    local hidden   -- part de scrollW absente de la largeur de départ
    local point, rel, relPoint, x0, y0

    local function Cursor()
        local x, y = GetCursorPosition()
        local s = frame:GetEffectiveScale()
        return x / s, y / s
    end

    local function OnUpdate()
        local x, y = Cursor()
        local chromeW = m.bodyX + m.scrollW + m.pad
        local cell = m.slot + m.gap

        local maxCols = math.floor((UIParent:GetWidth() * k - chromeW + m.gap) / cell)
        local cols = math.floor((startW + hidden + x - startX - chromeW + m.gap) / cell + 0.5)
        cols = Clamp(cols, m.fitCols, math.max(maxCols, m.fitCols))

        local maxH = math.floor((startH + startY - y) / H_STEP + 0.5) * H_STEP
        maxH = Clamp(maxH, math.max(MIN_H, m.minHeight or 0), UIParent:GetHeight() * k)

        ns.Resize.Set(m.id, cols, maxH)
        -- Coin haut-gauche fixe : on compense selon le coin d'ancrage du cadre.
        local dx = point:find("LEFT") and 0 or (frame:GetWidth() - startW)
        local dy = point:find("TOP") and 0 or -(frame:GetHeight() - startH)
        frame:ClearAllPoints()
        frame:SetPoint(point, rel, relPoint, x0 + dx, y0 + dy)
    end

    local function Stop()
        if not g:GetScript("OnUpdate") then return end
        g:SetScript("OnUpdate", nil)
        ns.UI.Movable.Save(frame)
    end

    g:SetScript("OnMouseDown", function(_, button)
        if button ~= "LeftButton" or InCombatLockdown() then return end
        frame = cfg.frame()
        m = cfg.metrics()
        k = UIParent:GetEffectiveScale() / frame:GetEffectiveScale()
        startX, startY = Cursor()
        startW, startH = frame:GetWidth(), frame:GetHeight()
        hidden = m.scrollW - (cfg.gutter() or m.scrollW)
        point, rel, relPoint, x0, y0 = frame:GetPoint()
        GameTooltip:Hide()
        g:SetScript("OnUpdate", OnUpdate)
    end)
    g:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" then
            Stop()
        elseif button == "RightButton" and not InCombatLockdown() then
            ns.Resize.Reset(cfg.metrics().id)
            ns.UI.Movable.Save(cfg.frame())
        end
    end)
    g:SetScript("OnHide", Stop)

    g:SetScript("OnEnter", function(s)
        if s:GetScript("OnUpdate") then return end
        GameTooltip:SetOwner(s, "ANCHOR_TOP")
        GameTooltip:AddLine(ns.L("RESIZE_TIP"), 1, 1, 1)
        GameTooltip:AddLine(ns.L(cfg.descKey), 1, 0.82, 0, true)
        GameTooltip:Show()
    end)
    g:SetScript("OnLeave", GameTooltip_Hide)
    return g
end

ns.UI.RegisterWidget({
    id = "resize", area = "footer", side = "right", order = 1,
    build = function(parent)
        return ns.UI.ResizeGrip.New(parent, {
            frame   = function() return ns.UI.Frame.GetFrame() end,
            metrics = function() return ns.UI.CurrentMetrics() end,
            gutter  = function() return ns.UI.Frame.GetGutter() end,
            descKey = "RESIZE_DESC",
        })
    end,
})
