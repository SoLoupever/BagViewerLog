local addonName, ns = ...

-- Remplace le sac Blizzard : ses cadres sont reparentés sur un cadre caché, ils ne
-- s'affichent jamais et aucun de leurs scripts ne tourne avec notre code.
-- Blizzard garde son état "ouvert/fermé" ; nos post-hooks l'alignent sur notre cadre.

local Frame = ns.UI.Frame

local hidden = CreateFrame("Frame")
hidden:Hide()

local function EachBlizzardBag(fn)
    if ContainerFrameContainer then
        fn(ContainerFrameContainer)
        for _, f in ipairs(ContainerFrameContainer.ContainerFrames or {}) do fn(f) end
    end
    if ContainerFrameCombinedBags then fn(ContainerFrameCombinedBags) end
end

EachBlizzardBag(function(f) f:SetParent(hidden) end)

-- Ouvert côté Blizzard => notre sac ouvert, sinon fermé.
local function Sync()
    if IsAnyBagOpen() then
        Frame.Show()
    else
        Frame.Hide()
    end
end

for _, name in ipairs({
    "OpenAllBags", "CloseAllBags",
    "OpenBackpack", "CloseBackpack",
    "OpenBag", "CloseBag", "ToggleBag",
}) do
    if _G[name] then hooksecurefunc(name, Sync) end
end

-- Banque : sac ouvert sans passer par Blizzard, qui le croit donc fermé. La touche B
-- "ouvre" alors côté Blizzard : c'est en fait une demande de fermeture.
local direct = false

function ns.UI.Frame.ShowDirect()
    direct = not IsAnyBagOpen()
    Frame.Show()
end

local function AfterToggle()
    if direct and IsAnyBagOpen() then
        Frame.Hide()   -- FRAME_HIDDEN remet Blizzard à "fermé"
    else
        Sync()
    end
end

for _, name in ipairs({ "ToggleAllBags", "ToggleBackpack" }) do
    if _G[name] then hooksecurefunc(name, AfterToggle) end
end

-- Fermeture de notre cadre (X, Échap) : Blizzard repasse à "fermé", sans script
-- puisque ses cadres ne sont pas visibles.
ns.On("FRAME_HIDDEN", function()
    direct = false
    EachBlizzardBag(function(f)
        if f ~= ContainerFrameContainer and f:IsShown() then f:Hide() end
    end)
end)
