local addonName, ns = ...

-- Or du joueur (zone footer) ; survol : or des autres personnages (ui/MoneyPopup.lua).

ns.UI.RegisterWidget({
    id = "money", area = "footer", side = "right", order = 2,
    build = function(parent)
        local box = CreateFrame("Frame", nil, parent)
        box:SetSize(1, 20)
        local fs = ns.UI.Font(box:CreateFontString(nil, "OVERLAY", "GameFontNormal"))
        fs:SetPoint("RIGHT")
        fs:SetJustifyH("RIGHT")

        local function Update()
            fs:SetText(C_CurrencyInfo.GetCoinTextureString(GetMoney()))
            box:SetWidth(math.max(fs:GetStringWidth(), 1))
        end

        -- Mis à jour à l'affichage ; fermé, l'événement ne coûte rien.
        local ev = CreateFrame("Frame", nil, parent)
        ev:RegisterEvent("PLAYER_MONEY")
        ev:SetScript("OnShow", Update)
        ev:SetScript("OnEvent", function()
            if ev:IsVisible() then Update() end
        end)
        ns.On("APPEARANCE_CHANGED", Update)   -- la police change la largeur

        ns.UI.MoneyPopup.Attach(box)
        Update()
        return box
    end,
})
