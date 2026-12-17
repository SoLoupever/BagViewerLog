local addonName, ns = ...

-- Barres de défilement modernes : ns.UI.ScrollFrame(parent) crée un ScrollFrame
-- Blizzard dont la barre est restylée (fine, sans flèches, thumb proportionnel).
-- Couleurs : champ `scrollbar` du thème actif (ui/themes/).

local BAR_W, THUMB_W, TRACK_W = 8, 6, 4
local OFFSET_X, INSET, MIN_THUMB = 10, 2, 24

local bars = {}   -- toutes les barres créées

local function PaintThumb(bar)
    local sb = ns.UI.CurrentTheme().scrollbar
    if not sb then return end
    local c = bar.bvlDown and sb.down or bar.bvlHover and sb.hover or sb.thumb
    bar.ThumbTexture:SetColorTexture(c[1], c[2], c[3], c[4])
end

local function Paint(bar, force)
    local t = ns.UI.CurrentTheme()
    local sb = t.scrollbar
    if not sb or (bar.bvlTheme == t.id and not force) then return end
    bar.bvlTheme = t.id
    local c = sb.track
    bar.bvlTrack:SetColorTexture(c[1], c[2], c[3], c[4])
    PaintThumb(bar)
end

-- Hauteur du thumb proportionnelle à la part visible du contenu.
local function Fit(scroll)
    local bar = scroll.ScrollBar
    local h, view = bar:GetHeight(), scroll:GetHeight()
    if h <= 0 or view <= 0 then return end
    local ratio = view / (view + scroll:GetVerticalScrollRange())
    bar.ThumbTexture:SetSize(THUMB_W, math.min(h, math.max(MIN_THUMB, h * ratio)))
end

local function Skin(scroll)
    local bar = scroll.ScrollBar

    bar:ClearAllPoints()
    bar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", OFFSET_X, -INSET)
    bar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", OFFSET_X, INSET)
    bar:SetWidth(BAR_W)
    bar:SetHitRectInsets(-6, -6, 0, 0)

    -- Flèches inutiles : la molette et le thumb suffisent.
    for _, b in ipairs({ bar.ScrollUpButton, bar.ScrollDownButton }) do
        b:SetAlpha(0)
        b:SetSize(1, 1)
        b:EnableMouse(false)
    end

    local track = bar:CreateTexture(nil, "BACKGROUND")
    track:SetWidth(TRACK_W)
    track:SetPoint("TOP")
    track:SetPoint("BOTTOM")
    bar.bvlTrack = track

    bar.ThumbTexture:SetSize(THUMB_W, MIN_THUMB)

    -- Masquée tant que le contenu tient dans le cadre (géré par Blizzard).
    scroll.scrollBarHideable = true
    bar:Hide()

    bar:HookScript("OnEnter", function(s) s.bvlHover = true; PaintThumb(s) end)
    bar:HookScript("OnLeave", function(s) s.bvlHover = false; PaintThumb(s) end)
    bar:HookScript("OnMouseDown", function(s) s.bvlDown = true; PaintThumb(s) end)
    bar:HookScript("OnMouseUp", function(s) s.bvlDown = false; PaintThumb(s) end)
    bar:HookScript("OnSizeChanged", function() Fit(scroll) end)
    scroll:HookScript("OnScrollRangeChanged", Fit)

    bars[#bars + 1] = bar
    Paint(bar, true)
end

function ns.UI.ScrollFrame(parent)
    local scroll = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    Skin(scroll)
    return scroll
end

ns.On("APPEARANCE_CHANGED", function()
    for i = 1, #bars do Paint(bars[i]) end
end)
