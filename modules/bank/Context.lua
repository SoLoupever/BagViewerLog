local addonName, ns = ...

-- Contexte de dépôt : type de banque affiché. Sert à griser dans le sac les
-- objets refusés par ce type (le grisage natif dépend du BankPanel, neutralisé).

ns.BankContext = {}

local bankType

local function Set(newType)
    if newType == bankType then return end
    bankType = newType
    ns.Fire("BANK_CONTEXT_CHANGED")
end

-- true / false si un type est affiché, nil sinon (rien à griser).
function ns.BankContext.Allows(location)
    if not bankType then return nil end
    return C_Bank.IsItemAllowedInBankType(bankType, location) and true or false
end

ns.On("BANK_VIEWED", Set)

local f = CreateFrame("Frame")
f:RegisterEvent("BANKFRAME_CLOSED")
f:SetScript("OnEvent", function() Set(nil) end)
