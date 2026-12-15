local addonName, ns = ...

-- Remplace l'affichage des banques Blizzard. Le BankFrame doit rester "affiché"
-- (son OnHide ferme l'interaction avec le banquier) : on le rend invisible et
-- minuscule au lieu de le masquer.

local bf = _G.BankFrame
if not bf then return end

local function Conceal(f)
    f:SetAlpha(0)
    f:SetScale(0.001)
end

-- Avant la 1re ouverture : même état qu'aux suivantes (le placement des
-- panneaux Blizzard se fait pendant OnShow).
Conceal(bf)

bf:HookScript("OnShow", function(self)
    Conceal(self)
    ns.UI.Bank.Show()
end)

bf:HookScript("OnHide", function()
    ns.UI.Bank.Hide()
end)

-- Cadre construit hors de l'ouverture du banquier.
local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    ns.UI.Bank.Preload()
end)
