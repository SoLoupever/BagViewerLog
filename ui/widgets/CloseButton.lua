local addonName, ns = ...

-- Bouton de fermeture Blizzard (zone title).

ns.UI.RegisterWidget({
    id = "close", area = "title", side = "right", order = 1,
    build = function(parent)
        local b = CreateFrame("Button", nil, parent, "UIPanelCloseButtonNoScripts")
        b:SetSize(26, 26)
        b:SetScript("OnClick", function() ns.Fire("CLOSE_REQUESTED") end)

        -- Croix plate des thèmes qui la demandent, à la place du bouton rouge.
        local x = b:CreateTexture(nil, "OVERLAY")
        x:SetAtlas("uitools-icon-close")
        x:SetSize(14, 14)
        x:SetPoint("CENTER")
        local function Look()
            local flat = ns.UI.CurrentTheme().flatClose and true or false
            x:SetShown(flat)
            for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture" }) do
                local t = b[get](b)
                if t then t:SetAlpha(flat and 0 or 1) end
            end
        end
        b:HookScript("OnEnter", function() x:SetVertexColor(1, 1, 1, 1) end)
        b:HookScript("OnLeave", function() x:SetVertexColor(1, 1, 1, 0.75) end)
        x:SetVertexColor(1, 1, 1, 0.75)
        ns.On("APPEARANCE_CHANGED", Look)
        Look()
        return b
    end,
})
