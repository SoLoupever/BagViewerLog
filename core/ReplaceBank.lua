local addonName, ns = ...

-- Remplace la banque Blizzard : son cadre est neutralisé (scripts retirés, parent
-- caché) et ne s'affiche jamais. L'interaction banquier reste ouverte côté serveur
-- jusqu'à C_Bank.CloseBankFrame ; notre cadre suit BANKFRAME_OPENED / CLOSED.

local bf = _G.BankFrame
if not bf then return end

local hidden = CreateFrame("Frame")
hidden:Hide()

bf:SetScript("OnShow", nil)
bf:SetScript("OnHide", nil)
bf:SetScript("OnEvent", nil)
bf:Hide()
bf:SetParent(hidden)

local driver = CreateFrame("Frame")
driver:RegisterEvent("PLAYER_LOGIN")
driver:RegisterEvent("BANKFRAME_OPENED")
driver:RegisterEvent("BANKFRAME_CLOSED")
driver:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_LOGIN" then
        self:UnregisterEvent(event)
        ns.UI.Bank.Preload()
    elseif event == "BANKFRAME_OPENED" then
        ns.UI.Bank.Show()
        ns.UI.Frame.ShowDirect()
    else
        ns.UI.Bank.Hide()
        ns.UI.Frame.Hide()
    end
end)
