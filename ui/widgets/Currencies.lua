local addonName, ns = ...

-- Monnaies suivies (zone footer, à gauche) : celles cochées "Afficher dans le sac à
-- dos" dans la fenêtre Monnaies de Blizzard. Survol : infobulle ; clic avec la touche
-- de lien : lien dans la discussion. Celles qui ne tiennent pas avant l'or sont masquées.

local ICON, GAP, MAX = 14, 12, 20

ns.UI.RegisterWidget({
    id = "currencies", area = "footer", side = "left", order = 1, flex = true,
    build = function(parent)
        local box = CreateFrame("Frame", nil, parent)
        box:SetHeight(20)
        local buttons = {}

        local function Button(i)
            local b = buttons[i]
            if b then return b end
            b = CreateFrame("Button", nil, box)
            b:SetHeight(20)
            b:SetID(i)
            b.icon = b:CreateTexture(nil, "ARTWORK")
            b.icon:SetSize(ICON, ICON)
            b.icon:SetPoint("LEFT")
            b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            b.text = ns.UI.Font(b:CreateFontString(nil, "OVERLAY", "GameFontHighlight"))
            b.text:SetPoint("LEFT", b.icon, "RIGHT", 4, 0)
            b:SetScript("OnEnter", function(s)
                GameTooltip:SetOwner(s, "ANCHOR_TOP")
                GameTooltip:SetBackpackToken(s:GetID())
                GameTooltip:Show()
            end)
            b:SetScript("OnLeave", GameTooltip_Hide)
            b:SetScript("OnClick", function(s)
                if IsModifiedClick("CHATLINK") then
                    HandleModifiedItemClick(C_CurrencyInfo.GetCurrencyLink(s.currencyID))
                end
            end)
            buttons[i] = b
            return b
        end

        -- Masque ce qui dépasse de la largeur libre.
        local function Fit()
            local room, x = box:GetWidth(), 0
            for i = 1, #buttons do
                local b = buttons[i]
                local fits = b.used and x + b:GetWidth() <= room
                b:SetShown(fits and true or false)
                if b.used then x = x + b:GetWidth() + GAP end
            end
        end

        local function Update()
            local n, x = 0, 0
            for i = 1, MAX do
                local info = C_CurrencyInfo.GetBackpackCurrencyInfo(i)
                if not info then break end
                n = i
                local b = Button(i)
                b.used, b.currencyID = true, info.currencyTypesID
                b.icon:SetTexture(info.iconFileID)
                b.text:SetText(BreakUpLargeNumbers(info.quantity))
                b:SetWidth(ICON + 4 + b.text:GetStringWidth())
                b:ClearAllPoints()
                b:SetPoint("LEFT", box, "LEFT", x, 0)
                x = x + b:GetWidth() + GAP
            end
            for i = n + 1, #buttons do buttons[i].used = false end
            Fit()
        end

        -- Un seul rendu par image, et seulement si le sac est ouvert.
        local queued = false
        local function Queue()
            if queued or not box:IsVisible() then return end
            queued = true
            C_Timer.After(0, function()
                queued = false
                if box:IsVisible() then Update() end
            end)
        end

        box:RegisterEvent("CURRENCY_DISPLAY_UPDATE")
        box:SetScript("OnEvent", Queue)
        box:SetScript("OnShow", Update)
        box:SetScript("OnSizeChanged", Fit)
        -- Case cochée ou décochée dans la fenêtre Monnaies.
        hooksecurefunc(C_CurrencyInfo, "SetCurrencyBackpack", Queue)
        hooksecurefunc(C_CurrencyInfo, "SetCurrencyBackpackByID", Queue)
        ns.On("APPEARANCE_CHANGED", Queue)

        Update()
        return box
    end,
})
