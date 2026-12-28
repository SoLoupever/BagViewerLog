local addonName, ns = ...

-- Recherche : mots (nom) et critères clé:valeur, combinés en ET.
-- q qualité (nom ou 0-8) · ilvl niveau d'objet · t type/sous-type · s emplacement
-- c catégorie. Opérateurs : >= <= > < et a-b. "-" devant un terme l'exclut.
-- Insensible à la casse et aux accents. Ne touche pas à l'UI : notifie via
-- SEARCH_CHANGED.

local GetItemClassInfo = C_Item.GetItemClassInfo
local GetItemSubClassInfo = C_Item.GetItemSubClassInfo
local GetItemInfoInstant = C_Item.GetItemInfoInstant
local GetItemNameByID = C_Item.GetItemNameByID

local MAX_QUALITY = 8
local SUB_STEP = 100

local query = ""
local terms = {}      -- { test = fn(entry) -> bool|nil, neg = bool }
local names = {}      -- lien | itemID -> nom replié, ou false ; vidé hors recherche
local classNames, subNames, slotNames, catNames = {}, {}, {}, {}

-- ── Repli de texte ────────────────────────────────────────────────
-- Minuscules sans accents (latin-1 en UTF-8 : octet 195 + octet suivant).
local ACCENT = {}
do
    local function Map(from, to, ch)
        for cp = from, to do ACCENT[string.char(cp - 64)] = ch end
    end
    Map(0xC0, 0xC5, "a"); Map(0xC7, 0xC7, "c"); Map(0xC8, 0xCB, "e")
    Map(0xCC, 0xCF, "i"); Map(0xD1, 0xD1, "n"); Map(0xD2, 0xD6, "o")
    Map(0xD9, 0xDC, "u"); Map(0xDD, 0xDD, "y")
    Map(0xE0, 0xE5, "a"); Map(0xE7, 0xE7, "c"); Map(0xE8, 0xEB, "e")
    Map(0xEC, 0xEF, "i"); Map(0xF1, 0xF1, "n"); Map(0xF2, 0xF6, "o")
    Map(0xF9, 0xFC, "u"); Map(0xFD, 0xFD, "y"); Map(0xFF, 0xFF, "y")
    ACCENT["\134"], ACCENT["\166"] = "ae", "ae"   -- Æ æ
end
local LIGATURE = { ["\146"] = "oe", ["\147"] = "oe" }   -- Œ œ (octet 197)

local function Fold(s)
    s = s:gsub("\195([\128-\191])", ACCENT)
    s = s:gsub("\197([\146\147])", LIGATURE)
    return s:lower()
end

-- ── Critères ──────────────────────────────────────────────────────
-- "280" | ">=280" | "<300" | "250-300" -> min, max (nil = sans borne) ; nil si invalide.
local function ParseRange(v, toNum)
    local a, b = v:match("^(.-)%-(.+)$")
    if a and a ~= "" then
        a, b = toNum(a), toNum(b)
        if a and b then return a, b end
        return nil
    end
    local op, rest = v:match("^([<>=]=?)(.+)$")
    if not op then op, rest = "=", v end
    local n = toNum(rest)
    if not n then return nil end
    if op == ">" then return n + 1, nil end
    if op == ">=" then return n, nil end
    if op == "<" then return nil, n - 1 end
    if op == "<=" then return nil, n end
    return n, n
end

local function InRange(n, lo, hi)
    return (not lo or n >= lo) and (not hi or n <= hi)
end

local qualityNames   -- rang -> nom replié (langue du client)

local function QualityNum(text)
    local n = tonumber(text)
    if n then return n end
    if not qualityNames then
        qualityNames = {}
        for q = 0, MAX_QUALITY do
            local label = _G["ITEM_QUALITY" .. q .. "_DESC"]
            if label then qualityNames[q] = Fold(label) end
        end
    end
    for q = 0, MAX_QUALITY do
        local label = qualityNames[q]
        if label and label:sub(1, #text) == text then return q end
    end
end

local function ClassName(id)
    local n = classNames[id]
    if not n then
        n = Fold(GetItemClassInfo(id) or "")
        classNames[id] = n
    end
    return n
end

local function SubName(classID, subID)
    local key = classID * SUB_STEP + subID
    local n = subNames[key]
    if not n then
        n = Fold(GetItemSubClassInfo(classID, subID) or "")
        subNames[key] = n
    end
    return n
end

local function SlotName(id)
    local n = slotNames[id]
    if not n then
        local loc = select(4, GetItemInfoInstant(id))
        n = loc and loc ~= "" and _G[loc] and Fold(_G[loc]) or ""
        slotNames[id] = n
    end
    return n
end

-- Libellé de la catégorie de l'objet et de son parent.
local function CategoryName(entry)
    local id = ns.ResolveCategory(entry)
    local n = catNames[id]
    if not n then
        local def = ns.GetCategory(id)
        n = ""
        if def then
            n = Fold(ns.GetCategoryLabel(def))
            local parent = def.parent and ns.GetCategory(def.parent)
            if parent then n = n .. " " .. Fold(ns.GetCategoryLabel(parent)) end
        end
        catNames[id] = n
    end
    return n
end

-- Nom replié (lien, sinon itemID) ; false si inconnu, relu plus tard.
local function NameOf(e)
    local key = e.link or e.id
    if not key then return false end
    local n = names[key]
    if not n then
        local raw = e.link and e.link:match("%[(.-)%]")
        if not raw or raw == "" then raw = e.id and GetItemNameByID(e.id) end
        n = raw and Fold(raw) or false
        names[key] = n
    end
    return n
end

-- Chaque fabrique renvoie test(entry) -> bool, ou nil si la valeur est invalide.
local BUILD = {
    q = function(v)
        local lo, hi = ParseRange(v, QualityNum)
        if not lo and not hi then return nil end
        return function(e)
            return e.quality ~= nil and InRange(e.quality, lo, hi)
        end
    end,

    ilvl = function(v)
        local lo, hi = ParseRange(v, tonumber)
        if not lo and not hi then return nil end
        return function(e)
            local IL = ns.ItemLevel
            local lvl = IL and IL.Get(e)
            return lvl ~= nil and InRange(lvl, lo, hi)
        end
    end,

    t = function(v)
        return function(e)
            local cls = e.classID
            if not cls then return false end
            if ClassName(cls):find(v, 1, true) then return true end
            local sub = e.subClassID
            return sub ~= nil and SubName(cls, sub):find(v, 1, true) ~= nil
        end
    end,

    s = function(v)
        return function(e)
            return e.id ~= nil and SlotName(e.id):find(v, 1, true) ~= nil
        end
    end,

    c = function(v)
        return function(e)
            return CategoryName(e):find(v, 1, true) ~= nil
        end
    end,
}

-- Mot simple : nom contenant le texte. nil si le nom est inconnu (objet ignoré).
local function NameTest(word)
    return function(e)
        local n = NameOf(e)
        if not n then return nil end
        return n:find(word, 1, true) ~= nil
    end
end

-- Renvoie test, neg, mot simple | nil ; nil pour un terme incomplet (ex. "q:" en cours de frappe).
local function Compile(token)
    local neg = false
    if #token > 1 and token:sub(1, 1) == "-" then
        neg, token = true, token:sub(2)
    end
    local key, value = token:match("^(%a+):(.*)$")
    local build = key and BUILD[key]
    if build then
        if value == "" then return nil end
        return build(value) or function() return false end, neg
    end
    return NameTest(token), neg, token
end

-- Remplit out ({ test, neg, word }) depuis un texte replié ; le renvoie.
local function Parse(text, out)
    wipe(out)
    for token in text:gmatch("%S+") do
        local test, neg, word = Compile(token)
        if test then out[#out + 1] = { test = test, neg = neg, word = word } end
    end
    return out
end

ns.Search = {}

function ns.Search.Set(text)
    text = Fold(strtrim(text or ""))
    if text == query then return end
    query = text
    Parse(text, terms)
    if text == "" then wipe(names) end
    ns.Fire("SEARCH_CHANGED", query)
end

-- Emplacement vide ou recherche vide : toujours visible.
function ns.Search.Matches(entry)
    local n = #terms
    if n == 0 or not entry.link then return true end
    for i = 1, n do
        local t = terms[i]
        local ok = t.test(entry)
        if ok ~= nil then
            if t.neg then ok = not ok end
            if not ok then return false end
        end
    end
    return true
end

-- Recherche indépendante de celle du sac (historique).
ns.Search.Fold = Fold

function ns.Search.Parse(text)
    text = Fold(strtrim(text or ""))
    if text == "" and query == "" then wipe(names) end
    return Parse(text, {})
end

-- list : termes de Parse. skip[i] : terme déjà satisfait. Contrairement à
-- Matches, un objet au nom inconnu ne correspond pas.
function ns.Search.Test(list, entry, skip)
    for i = 1, #list do
        if not skip[i] then
            local ok = list[i].test(entry)
            if ok == nil then return false end
            if list[i].neg then ok = not ok end
            if not ok then return false end
        end
    end
    return true
end

-- Libellés de catégories : relus après un changement (renommage, langue).
ns.On("CATEGORIES_CHANGED", function() wipe(catNames) end)
