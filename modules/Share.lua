local addonName, ns = ...

-- Export / import d'une catégorie perso (sous-catégories, filtres et objets
-- classés à la main) sous forme de texte à copier-coller.
-- Format : "BVL1:" + valeur sérialisée. Texte ASCII sans espace ; seules les
-- données sont lues (jamais de code exécuté). Import : toujours de nouvelles
-- catégories ; un objet déjà classé ailleurs est déplacé.
-- Doit être chargé après Custom, Filter et Assign.

local PREFIX, VERSION = "BVL1:", 1
local MAX_DEPTH, MAX_VALUES = 8, 20000
local MAX_NAME, MAX_ITEMS, MAX_KIDS, MAX_ITEM_ID = 40, 2000, 50, 10000000

ns.Share = {}

-- ── Sérialisation ─────────────────────────────────────────────────
-- Valeurs : n<nombre> s<texte> t f {a,b} {k=v,...} ; texte encodé en %XX
-- sauf [A-Za-z0-9].
local function Enc(s)
    return (s:gsub("[^A-Za-z0-9]", function(c) return ("%%%02X"):format(c:byte()) end))
end

local function Dec(s)
    return (s:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end))
end

local function KeyLess(a, b)
    local ta, tb = type(a), type(b)
    if ta ~= tb then return ta == "number" end
    return a < b
end

local function Write(v, out)
    local t = type(v)
    if t == "number" then
        out[#out + 1] = "n" .. Enc(tostring(v))
    elseif t == "string" then
        out[#out + 1] = "s" .. Enc(v)
    elseif t == "boolean" then
        out[#out + 1] = v and "t" or "f"
    elseif t == "table" then
        local count = 0
        for _ in pairs(v) do count = count + 1 end
        local isArray = true
        for i = 1, count do
            if v[i] == nil then isArray = false break end
        end
        out[#out + 1] = "{"
        if isArray then
            for i = 1, count do
                if i > 1 then out[#out + 1] = "," end
                Write(v[i], out)
            end
        else
            local keys = {}
            for k in pairs(v) do keys[#keys + 1] = k end
            table.sort(keys, KeyLess)
            for i, k in ipairs(keys) do
                if i > 1 then out[#out + 1] = "," end
                Write(k, out)
                out[#out + 1] = "="
                Write(v[k], out)
            end
        end
        out[#out + 1] = "}"
    end
end

-- Retourne valeur, position suivante ; nil en cas d'erreur.
local function Read(s, pos, depth, budget)
    budget.n = budget.n + 1
    if depth > MAX_DEPTH or budget.n > MAX_VALUES then return nil end
    local c = s:sub(pos, pos)

    if c == "n" or c == "s" then
        local raw, nextPos = s:match("^([A-Za-z0-9%%]*)()", pos + 1)
        if raw:gsub("%%%x%x", ""):find("%%") then return nil end
        local str = Dec(raw)
        if c == "s" then return str, nextPos end
        local num = tonumber(str)
        if not num then return nil end
        return num, nextPos
    elseif c == "t" then
        return true, pos + 1
    elseif c == "f" then
        return false, pos + 1
    elseif c ~= "{" then
        return nil
    end

    local t, n = {}, 0
    pos = pos + 1
    if s:sub(pos, pos) == "}" then return t, pos + 1 end
    while true do
        local v, p = Read(s, pos, depth + 1, budget)
        if not p then return nil end
        if s:sub(p, p) == "=" then
            if type(v) ~= "number" and type(v) ~= "string" then return nil end
            local val, p2 = Read(s, p + 1, depth + 1, budget)
            if not p2 then return nil end
            t[v], pos = val, p2
        else
            n = n + 1
            t[n], pos = v, p
        end
        local d = s:sub(pos, pos)
        if d == "}" then return t, pos + 1 end
        if d ~= "," then return nil end
        pos = pos + 1
    end
end

-- ── Export ────────────────────────────────────────────────────────
local function Node(id)
    local def = ns.GetCategory(id)
    local node = { n = def.label }
    local f = ns.Filter.Get(id)
    if f and next(f) then node.f = f end
    local items = ns.Assign.GetItems(id)
    if #items > 0 then node.i = items end
    if not def.parent then
        local kids = {}
        for _, kid in ipairs(ns.GetChildren(id)) do
            if kid.custom then kids[#kids + 1] = Node(kid.id) end
        end
        if #kids > 0 then node.k = kids end
    end
    return node
end

-- Texte d'export d'une catégorie perso, ou nil.
function ns.Share.Export(catID)
    local def = ns.GetCategory(catID)
    if not def or not def.custom then return nil end
    local out = {}
    Write({ v = VERSION, c = Node(catID) }, out)
    return PREFIX .. table.concat(out)
end

-- ── Import ────────────────────────────────────────────────────────
-- Valide un nœud lu ; retourne un nœud propre ou nil (rejet complet).
local function Clean(node, depth)
    if type(node) ~= "table" or type(node.n) ~= "string" then return nil end
    local name = strtrim(node.n)
    if name == "" or #name > MAX_NAME then return nil end

    local out = { name = name, filter = type(node.f) == "table" and node.f or nil, items = {}, kids = {} }
    if type(node.i) == "table" then
        for _, id in ipairs(node.i) do
            if #out.items >= MAX_ITEMS then break end
            if type(id) == "number" and id >= 1 and id <= MAX_ITEM_ID and id == math.floor(id)
                and C_Item.GetItemInfoInstant(id) then
                out.items[#out.items + 1] = id
            end
        end
    end
    if node.k ~= nil then
        if depth > 1 or type(node.k) ~= "table" or #node.k > MAX_KIDS then return nil end
        for i, kid in ipairs(node.k) do
            out.kids[i] = Clean(kid, depth + 1)
            if not out.kids[i] then return nil end
        end
    end
    return out
end

-- Crée la catégorie ; retourne l'id et le total (catégories, objets).
local function Create(node, parent)
    local id = ns.Custom.Add(node.name, parent)
    if not id then return nil, 0, 0 end
    if node.filter then ns.Filter.Set(id, node.filter) end
    ns.Assign.SetMany(node.items, id)
    local cats, items = 1, #node.items
    for _, kid in ipairs(node.kids) do
        local _, c, i = Create(kid, id)
        cats, items = cats + c, items + i
    end
    return id, cats, items
end

-- Retourne id racine, nb de catégories, nb d'objets ; ou nil, clé d'erreur.
function ns.Share.Import(text)
    text = (text or ""):gsub("%s", "")
    if text:sub(1, #PREFIX) ~= PREFIX then return nil, "SHARE_ERR_FORMAT" end
    local data, pos = Read(text, #PREFIX + 1, 1, { n = 0 })
    if not pos or pos <= #text or type(data) ~= "table" then return nil, "SHARE_ERR_FORMAT" end
    if data.v ~= VERSION then return nil, "SHARE_ERR_VERSION" end
    local root = Clean(data.c, 0)
    if not root then return nil, "SHARE_ERR_FORMAT" end
    return Create(root, nil)
end
