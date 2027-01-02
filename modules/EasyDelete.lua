local addonName, ns = ...

-- Suppression facile : la fenêtre de Blizzard ne montre plus que la question et les
-- boutons Oui / Non (sans la consigne ni la case à remplir). Le mot est écrit dans la
-- case cachée. Le joueur valide lui-même avec Oui : l'addon ne confirme jamais.
-- Réglage : "easyDelete" = false si désactivé (activé par défaut).

local POPUPS = {
    DELETE_GOOD_ITEM       = true,
    DELETE_GOOD_QUEST_ITEM = true,
}

ns.EasyDelete = {}

function ns.EasyDelete.IsEnabled()
    return ns.Settings.Get("easyDelete") ~= false
end

function ns.EasyDelete.SetEnabled(on)
    ns.Settings.Set("easyDelete", on and true or false)
end

-- Retire les lignes qui demandent de taper le mot ; l'avertissement de quête reste.
local function WithoutInstruction(text)
    local kept = {}
    for line in (text:gsub("|n", "\n") .. "\n"):gmatch("(.-)\n") do
        if #kept == 0 or not line:find(DELETE_ITEM_CONFIRM_STRING, 1, true) then
            kept[#kept + 1] = line
        end
    end
    return (table.concat(kept, "\n"):gsub("%s+$", ""))
end

hooksecurefunc("StaticPopup_Show", function(which)
    if not POPUPS[which] or not ns.EasyDelete.IsEnabled() then return end
    local dialog = StaticPopup_FindVisible(which)
    local box = dialog and dialog:GetEditBox()
    if not box then return end
    box:SetText(DELETE_ITEM_CONFIRM_STRING)
    dialog:GetButton1():Enable()
    -- Case cachée et sans focus : Entrée ne détruit rien, il faut cliquer sur Oui.
    -- Blizzard la réaffiche de lui-même à la prochaine fenêtre qui en a une.
    box:ClearFocus()
    box:Hide()
    local text = dialog:GetTextFontString():GetText()
    if text then dialog:SetText(WithoutInstruction(text)) end
    -- Recale les boutons sous le texte et réajuste la hauteur.
    dialog:SetupElementAnchoring()
    dialog:Resize()
end)
