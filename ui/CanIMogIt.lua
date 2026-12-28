local addonName, ns = ...

-- Icônes de Can I Mog It (transmog) sur nos boutons d'objet. Il ne décore que les
-- cadres Blizzard et quelques addons de sacs : on appelle ses fonctions d'overlay
-- après les pastilles. Sans l'addon, ce fichier ne fait rien.

if not (CanIMogIt and CIMI_AddToFrame and CIMI_SetIcon) then return end

local buttons = {}   -- bouton décoré -> true

local function Hide(overlay)
    overlay.CIMIIconTexture:SetShown(false)
    overlay:SetScript("OnUpdate", nil)
end

-- Aussi rappelée par Can I Mog It tant que les données de l'objet manquent.
local function Update(overlay)
    local btn = overlay:GetParent()
    local entry = btn.entry
    if not (CIMI_CheckOverlayIconEnabled() and entry and entry.id) then
        return Hide(overlay)
    end
    if btn.kind.container then
        -- Vrai emplacement : sac et case donnent aussi l'état de liaison.
        CIMI_SetIcon(overlay, Update,
            CanIMogIt:GetTooltipText(nil, btn:GetParent():GetID(), btn:GetID()))
    else
        -- Coffre de guilde, historique : seul le lien est connu.
        local link = entry.link or select(2, C_Item.GetItemInfo(entry.id))
        if not link then return CIMI_SetIcon(overlay, Update, nil) end
        CIMI_SetIcon(overlay, Update, CanIMogIt:GetTooltipText(link))
    end
end

hooksecurefunc(ns.UI, "ApplyBadges", function(btn)
    if not btn.CanIMogItOverlay then CIMI_AddToFrame(btn, Update) end
    buttons[btn] = true
    Update(btn.CanIMogItOverlay)
end)

-- Case vidée ou emplacement libre.
hooksecurefunc(ns.UI, "HideBadges", function(btn)
    if btn.CanIMogItOverlay then Hide(btn.CanIMogItOverlay) end
end)

-- Option changée, apparence apprise : boutons affichés à revoir.
local function Refresh()
    for btn in pairs(buttons) do
        if btn:IsVisible() then Update(btn.CanIMogItOverlay) end
    end
end
CanIMogIt:RegisterMessage("OptionUpdate", Refresh)
CanIMogIt:RegisterMessage("ResetCache", Refresh)
