local addonName, ns = ...

-- Achat du prochain onglet de la banque affichée (personnage ou bataillon).
-- Clic sécurisé sur le bouton d'achat Blizzard : la popup CONFIRM_BUY_BANK_TAB
-- doit venir du code Blizzard, sinon PurchaseBankTab est refusé (taint).
-- Le bouton Blizzard agit sur son type actif : actif seulement s'il correspond.

ns.UI.RegisterWidget({
    id = "bankbuy", area = "bankbar", side = "right", order = 3,
    build = function(parent)
        local b = ns.UI.Button(parent, 26, 26, "+", "SecureActionButtonTemplate")
        b:SetAttribute("type", "click")
        b:RegisterForClicks("AnyUp", "AnyDown")
        local bankType

        local function Update()
            local bf = _G.BankFrame
            local target = bf and bf.BankPanel and bf.BankPanel.PurchaseTab
            local show = target ~= nil and bankType ~= nil
                and C_Bank.FetchBankLockedReason(bankType) == nil
                and not C_Bank.HasMaxBankTabs(bankType)
            b:SetShown(show)
            if not show then return end
            if not InCombatLockdown() then b:SetAttribute("clickbutton", target) end
            local can = C_Bank.CanPurchaseBankTab(bankType) and bf:GetActiveBankType() == bankType
            b:SetEnabled(can)
            b:SetAlpha(can and 1 or 0.4)
        end

        b:HookScript("OnEnter", function(s)
            local data = bankType and C_Bank.FetchNextPurchasableBankTabData(bankType)
            GameTooltip:SetOwner(s, "ANCHOR_TOP")
            GameTooltip:AddLine(ns.L("BANK_BUY_TAB_TIP"), 1, 1, 1)
            if data then
                GameTooltip:AddLine(ns.L("BANK_BUY_TAB_COST"):format(
                    C_CurrencyInfo.GetCoinTextureString(data.tabCost)), 1, 0.82, 0)
                if not data.canAfford then
                    GameTooltip:AddLine(ns.L("BANK_BUY_TAB_NO_FUNDS"), 1, 0.3, 0.3)
                end
            end
            GameTooltip:Show()
        end)
        b:HookScript("OnLeave", GameTooltip_Hide)

        -- bankType : type affiché (nil si aucun), émis par le cadre de banque.
        ns.On("BANK_VIEWED", function(newType)
            bankType = newType
            Update()
        end)

        -- Fermé, les événements ne coûtent rien.
        local ev = CreateFrame("Frame", nil, parent)
        ev:RegisterEvent("BANK_TABS_CHANGED")
        ev:RegisterEvent("PLAYER_MONEY")
        ev:RegisterEvent("ACCOUNT_MONEY")
        ev:SetScript("OnEvent", function()
            if ev:IsVisible() then Update() end
        end)

        b:Hide()
        return b
    end,
})
