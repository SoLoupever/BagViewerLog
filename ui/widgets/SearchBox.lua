local addonName, ns = ...

-- Barre de recherche (zone toolbar, remplit l'espace libre).

ns.UI.RegisterWidget({
    id = "search", area = "toolbar", side = "left", order = 1, flex = true,
    build = function(parent)
        local box = ns.UI.EditBox(parent, 26, 60)

        local hint = box:CreateFontString(nil, "OVERLAY", "GameFontDisable")
        hint:SetPoint("LEFT", 8, 0)
        hint:SetText(ns.L("SEARCH_PLACEHOLDER"))

        local function UpdateHint()
            hint:SetShown(box:GetText() == "" and not box:HasFocus())
        end

        box:SetScript("OnTextChanged", function(s)
            ns.Search.Set(s:GetText())
            UpdateHint()
        end)
        box:HookScript("OnEditFocusGained", UpdateHint)
        box:HookScript("OnEditFocusLost", UpdateHint)

        -- Aide sur la syntaxe de recherche.
        local HELP = {
            "SEARCH_HELP_NAME", "SEARCH_HELP_QUALITY", "SEARCH_HELP_ILVL",
            "SEARCH_HELP_TYPE", "SEARCH_HELP_SLOT", "SEARCH_HELP_CATEGORY",
            "SEARCH_HELP_EXCLUDE",
        }
        box:HookScript("OnEnter", function(s)
            GameTooltip:SetOwner(s, "ANCHOR_LEFT")
            GameTooltip:AddLine(ns.L("SEARCH_HELP_TITLE"), 1, 1, 1)
            for i = 1, #HELP do
                GameTooltip:AddLine(ns.L(HELP[i]), 1, 0.82, 0, true)
            end
            GameTooltip:Show()
        end)
        box:HookScript("OnLeave", GameTooltip_Hide)

        -- Fermeture du sac : la recherche repart à zéro.
        ns.On("FRAME_HIDDEN", function()
            box:SetText("")
            box:ClearFocus()
        end)

        ns.Fire("SEARCHBOX_CREATED", box)
        return box
    end,
})
