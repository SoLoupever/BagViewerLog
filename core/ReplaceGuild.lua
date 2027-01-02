local addonName, ns = ...

-- Remplace l'affichage du coffre de guilde Blizzard (chargé à la demande).
-- GuildBankFrame reste affiché (Blizzard charge les onglets à son ouverture) mais
-- invisible et minuscule. « Cadre Blizzard » le rend visible (journal, infos, achat
-- d'onglet) ; « retour » revient à notre vue.

local native = false   -- cadre Blizzard demandé
local hooked = false

local function Conceal(gb)
    gb:SetAlpha(0)
    gb:SetScale(0.001)
end

local function Reveal(gb)
    gb:SetAlpha(1)
    gb:SetScale(1)
end

-- Blizzard règle la largeur de deux fonds (titre de l'onglet, limite de retrait) sur
-- celle de leur texte, mesurée à l'échelle minuscule : ils débordent de la fenêtre.
-- Recalcul à l'échelle normale. Noms : cadre à mixin, puis ancien cadre (globales).
local function FitBackground(label, bg)
    if label and bg then bg:SetWidth(label:GetStringWidth() + 20) end
end

local function Refit(gb)
    if gb.Update then gb:Update() elseif GuildBankFrame_Update then GuildBankFrame_Update() end
    FitBackground(gb.TabTitle or GuildBankTabTitle, gb.TabTitleBG or GuildBankTabTitleBackground)
    FitBackground(gb.LimitLabel or GuildBankLimitLabel, gb.TabLimitBG or GuildBankTabLimitBackground)
end

local function Hook(gb)
    hooked = true

    gb:HookScript("OnShow", function(self)
        if native then return end
        Conceal(self)
        ns.UI.Guild.Show()
    end)

    gb:HookScript("OnHide", function(self)
        native = false
        Reveal(self)
        ns.UI.Guild.Hide()
    end)

    ns.UI.GuildReturn.Attach(gb, function()
        native = false
        Conceal(gb)
        ns.UI.Guild.Show()
    end)

    ns.On("GUILD_BLIZZARD_REQUESTED", function()
        native = true
        Reveal(gb)
        ns.UI.Guild.Hide(true)
        -- Image suivante : la nouvelle échelle est alors prise en compte par les textes.
        C_Timer.After(0, function()
            if native and gb:IsShown() then Refit(gb) end
        end)
    end)
end

local function TryHook()
    local gb = _G.GuildBankFrame
    if hooked or not gb then return end
    Hook(gb)
end

TryHook()
if not hooked then
    local f = CreateFrame("Frame")
    f:RegisterEvent("ADDON_LOADED")
    f:SetScript("OnEvent", function(self)
        TryHook()
        if hooked then self:UnregisterAllEvents() end
    end)
end

-- Cadre construit hors de l'ouverture du coffre.
local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    ns.UI.Guild.Preload()
end)
