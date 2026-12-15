local addonName, ns = ...

-- Fenêtre d'export (texte en lecture seule, déjà sélectionné) et d'import
-- (zone de collage). ns.UI.ShareDialog.Export(name, text)
-- ns.UI.ShareDialog.Import(fn) ; fn(text) -> ok, message.

local C = ns.UI.Colors
local K = ns.UI.OptionsKit

local W, H, PAD = 460, 330, 16
local OK_COLOR = { 0.45, 0.85, 0.50 }

local D = {}
ns.UI.ShareDialog = D

local frame, title, hint, edit, status, btnAction
local locked      -- texte imposé en mode export
local onImport

local function SetStatus(text, color)
    status:SetText(text or "")
    if color then status:SetTextColor(color[1], color[2], color[3], 1) end
end

local function Build()
    frame = ns.UI.Flat(UIParent, "bg", "border")
    frame:SetSize(W, H)
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    frame:EnableMouse(true)
    frame:SetPoint("CENTER")
    frame:Hide()

    title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", 0, -14)
    title:SetTextColor(C.text[1], C.text[2], C.text[3], 1)

    hint = K.Desc(frame, "")
    hint:SetPoint("TOPLEFT", PAD, -44)
    hint:SetPoint("RIGHT", frame, "RIGHT", -PAD, 0)

    local box = ns.UI.Flat(frame, "bg", "innerBorder")
    box:SetPoint("TOPLEFT", PAD, -84)
    box:SetPoint("BOTTOMRIGHT", -PAD, 92)

    local scroll = CreateFrame("ScrollFrame", nil, box, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 6, -6)
    scroll:SetPoint("BOTTOMRIGHT", -28, 6)

    edit = CreateFrame("EditBox", nil, scroll)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetFontObject("ChatFontNormal")
    edit:SetWidth(W - PAD * 2 - 34)
    scroll:SetScrollChild(edit)
    scroll:SetScript("OnMouseDown", function() edit:SetFocus() end)
    edit:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
    edit:SetScript("OnTextChanged", function(s, user)
        if locked then
            if user then s:SetText(locked); s:HighlightText() end
        else
            btnAction:SetEnabled(s:GetText() ~= "")
            btnAction:SetAlpha(s:GetText() ~= "" and 1 or 0.4)
            if user then SetStatus("") end
        end
    end)

    status = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    status:SetPoint("BOTTOMLEFT", PAD, 62)
    status:SetPoint("BOTTOMRIGHT", -PAD, 62)
    status:SetJustifyH("LEFT")

    local close = K.Button(frame, 100, 28, ns.L("SHARE_CLOSE"))
    close:SetPoint("BOTTOMRIGHT", -PAD, PAD)
    close:SetScript("OnClick", function() frame:Hide() end)

    btnAction = K.Button(frame, 120, 28, ns.L("SHARE_IMPORT"), "primary")
    btnAction:SetPoint("BOTTOMRIGHT", -(PAD + 106), PAD)
    btnAction:SetScript("OnClick", function()
        local ok, msg = onImport(edit:GetText())
        SetStatus(msg, ok and OK_COLOR or C.danger)
        if ok then edit:SetText("") end
    end)
end

local function Open(titleText, hintText)
    if not frame then Build() end
    title:SetText(titleText)
    hint:SetText(hintText)
    SetStatus("")
    frame:Show()
end

function D.Export(name, text)
    Open(ns.L("SHARE_EXPORT_TITLE"):format(name), ns.L("SHARE_EXPORT_HINT"))
    locked, onImport = text, nil
    btnAction:Hide()
    edit:SetText(text)
    edit:SetFocus()
    edit:HighlightText()
end

function D.Import(fn)
    Open(ns.L("SHARE_IMPORT_TITLE"), ns.L("SHARE_IMPORT_HINT"))
    locked, onImport = nil, fn
    btnAction:Show()
    edit:SetText("")
    edit:SetFocus()
end

function D.Hide()
    if frame then frame:Hide() end
end
