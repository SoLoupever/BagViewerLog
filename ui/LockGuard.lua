local addonName, ns = ...

-- Objet verrouillé, marchand ouvert : un cadre invisible posé sur le bouton arrête
-- le clic droit (vente). Clic gauche, glisser et infobulle passent au travers.

local guards = {}   -- bouton -> cadre
local locked = {}   -- bouton -> true
local open = false

local function Guard(btn)
    local g = guards[btn]
    -- SetPassThroughButtons / SetPropagateMouseMotion : interdits en combat.
    if g or InCombatLockdown() then return g end
    g = CreateFrame("Button", nil, btn)
    g:Hide()
    g:SetAllPoints()
    g:SetFrameLevel(btn:GetFrameLevel() + 5)
    g:RegisterForClicks("RightButtonUp")
    g:SetPassThroughButtons("LeftButton", "MiddleButton")
    g:SetPropagateMouseMotion(true)
    g:SetScript("OnClick", function()
        UIErrorsFrame:AddExternalErrorMessage(ns.L("LOCK_BLOCKED"))
    end)
    guards[btn] = g
    return g
end

ns.UI.LockGuard = {}

function ns.UI.LockGuard.Update(btn, on)
    if not on and not locked[btn] then return end
    locked[btn] = on or nil
    local g = on and Guard(btn) or guards[btn]
    if g then g:SetShown(on and open) end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("MERCHANT_SHOW")
frame:RegisterEvent("MERCHANT_CLOSED")
frame:RegisterEvent("PLAYER_REGEN_ENABLED")   -- cadres non créés pendant le combat
frame:SetScript("OnEvent", function(_, event)
    if event ~= "PLAYER_REGEN_ENABLED" then open = event == "MERCHANT_SHOW" end
    for btn in pairs(locked) do
        local g = Guard(btn)
        if g then g:SetShown(open) end
    end
end)
