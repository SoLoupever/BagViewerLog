local addonName, ns = ...

-- Fenêtre du lien Discord : lien pré-sélectionné, prêt pour Ctrl+C
-- (aucune API pour ouvrir une URL). ns.UI.DiscordDialog.Show()

local C = ns.UI.Colors
local K = ns.UI.OptionsKit

local LINK = "https://discord.gg/2gfEKGAT46"
local W, H, PAD = 380, 140, 16

local D = {}
ns.UI.DiscordDialog = D

local frame, title, hint, edit

local function Build()
    frame = ns.UI.Flat(UIParent, "bg", "border")
    frame:SetSize(W, H)
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    frame:EnableMouse(true)
    frame:SetPoint("CENTER")
    frame:Hide()
    _G["BagViewerLogDiscord"] = frame
    table.insert(UISpecialFrames, "BagViewerLogDiscord")

    title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", 0, -14)
    title:SetTextColor(C.text[1], C.text[2], C.text[3], 1)

    hint = K.Desc(frame, "")
    hint:SetPoint("TOPLEFT", PAD, -42)
    hint:SetPoint("RIGHT", frame, "RIGHT", -PAD, 0)

    local box = ns.UI.Flat(frame, "bg", "innerBorder")
    box:SetPoint("TOPLEFT", PAD, -62)
    box:SetPoint("TOPRIGHT", -PAD, -62)
    box:SetHeight(26)

    edit = CreateFrame("EditBox", nil, box)
    edit:SetPoint("TOPLEFT", 6, 0)
    edit:SetPoint("BOTTOMRIGHT", -6, 0)
    edit:SetAutoFocus(false)
    edit:SetFontObject("ChatFontNormal")
    edit:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
    edit:SetScript("OnEditFocusGained", function(s) s:HighlightText() end)
    -- lecture seule : toute saisie restaure le lien
    edit:SetScript("OnTextChanged", function(s, user)
        if user then s:SetText(LINK); s:HighlightText() end
    end)

    local close = K.Button(frame, 100, 28, ns.L("SHARE_CLOSE"))
    close:SetPoint("BOTTOMRIGHT", -PAD, PAD)
    close:SetScript("OnClick", function() frame:Hide() end)
end

function D.Show()
    if not frame then Build() end
    title:SetText(ns.L("DISCORD_TITLE"))
    hint:SetText(ns.L("DISCORD_HINT"))
    edit:SetText(LINK)
    frame:Show()
    frame:Raise()
    edit:SetFocus()
    edit:HighlightText()
end

function D.Hide()
    if frame then frame:Hide() end
end

ns.On("FRAME_HIDDEN", D.Hide)
