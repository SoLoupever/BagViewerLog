local addonName, ns = ...

-- Poignée de redimensionnement (zone footer, tout à droite).
-- Largeur : nombre de colonnes de la grille ; hauteur : plafond avant défilement.

local SIZE, H_STEP, MIN_H = 16, 20, 200
local TEX = "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-"

local function Clamp(v, lo, hi)
    return math.max(lo, math.min(hi, v))
end

ns.UI.RegisterWidget({
    id = "resize", area = "footer", side = "right", order = 1,
    build = function(parent)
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
            local cols = math.floor((startW + x - startX - chromeW + m.gap) / cell + 0.5)
            cols = Clamp(cols, m.fitCols, math.max(maxCols, m.fitCols))

            local maxH = math.floor((startH + startY - y) / H_STEP + 0.5) * H_STEP
            maxH = Clamp(maxH, math.max(MIN_H, m.minHeight or 0), UIParent:GetHeight() * k)

            ns.Resize.Set(m.id, cols, maxH)
            -- Coin haut-gauche fixe : le cadre est ancré par son coin bas-droit.
            frame:ClearAllPoints()
            frame:SetPoint(point, rel, relPoint,
                x0 + frame:GetWidth() - startW, y0 - (frame:GetHeight() - startH))
        end

        local function Stop()
            if not g:GetScript("OnUpdate") then return end
            g:SetScript("OnUpdate", nil)
            ns.UI.Movable.Save(frame)
        end

        g:SetScript("OnMouseDown", function(_, button)
            if button ~= "LeftButton" or InCombatLockdown() then return end
            frame = ns.UI.Frame.GetFrame()
            m = ns.UI.CurrentMetrics()
            k = UIParent:GetEffectiveScale() / frame:GetEffectiveScale()
            startX, startY = Cursor()
            startW, startH = frame:GetWidth(), frame:GetHeight()
            point, rel, relPoint, x0, y0 = frame:GetPoint()
            GameTooltip:Hide()
            g:SetScript("OnUpdate", OnUpdate)
        end)
        g:SetScript("OnMouseUp", function(_, button)
            if button == "LeftButton" then
                Stop()
            elseif button == "RightButton" and not InCombatLockdown() then
                ns.Resize.Reset(ns.UI.CurrentMetrics().id)
                ns.UI.Movable.Save(ns.UI.Frame.GetFrame())
            end
        end)
        g:SetScript("OnHide", Stop)

        g:SetScript("OnEnter", function(s)
            if s:GetScript("OnUpdate") then return end
            GameTooltip:SetOwner(s, "ANCHOR_TOP")
            GameTooltip:AddLine(ns.L("RESIZE_TIP"), 1, 1, 1)
            GameTooltip:AddLine(ns.L("RESIZE_DESC"), 1, 0.82, 0, true)
            GameTooltip:Show()
        end)
        g:SetScript("OnLeave", GameTooltip_Hide)
        return g
    end,
})
