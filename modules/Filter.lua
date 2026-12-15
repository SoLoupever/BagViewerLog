local addonName, ns = ...

-- Filtres des catégories perso, stockés dans le réglage "filters" = { [catID] = filtre }.
-- filtre = { class = {[classID]=true}, sub = {[classID*100+subClassID]=true},
--            slot = {[equipLoc]=true}, quality = {[q]=true}, ilvlMin, ilvlMax, name }.
-- ET entre critères, OU entre les valeurs d'un critère. Sans sous-type coché,
-- tous ceux du type passent. Doit être chargé après modules/Custom.lua.

local PRIORITY = 15   -- après camelote grise (10), avant les catégories de base
local SUB_STEP = 100
local SETS = { "class", "sub", "slot", "quality" }
local MAX_ILVL, MAX_NAME = 10000, 60

local GetItemInfoInstant = C_Item.GetItemInfoInstant
local GetItemNameByID = C_Item.GetItemNameByID

local SLOT_ALIAS = {
    INVTYPE_ROBE        = "INVTYPE_CHEST",
    INVTYPE_RANGEDRIGHT = "INVTYPE_RANGED",
}

local compiled   = {}   -- catID -> filtre prêt à tester (nil = vide)
local registered = {}   -- catID -> true
local slotOf, nameOf = {}, {}

ns.Filter = {}

local function Store()
    return ns.Settings.Table("filters")
end

local function Slot(id)
    local s = slotOf[id]
    if not s then
        local loc = select(4, GetItemInfoInstant(id)) or ""
        s = SLOT_ALIAS[loc] or loc
        slotOf[id] = s
    end
    return s
end

-- Nom en minuscules ; nil tant que le client ne l'a pas en cache.
local function Name(id)
    local n = nameOf[id]
    if not n then
        n = GetItemNameByID(id)
        if not n then return nil end
        n = n:lower()
        nameOf[id] = n
    end
    return n
end

local function Compile(f)
    local c = {}
    local any = false
    for _, k in ipairs(SETS) do
        if f[k] and next(f[k]) then
            c[k] = f[k]
            any = true
        end
    end
    if c.sub then
        c.subOf = {}
        for key in pairs(c.sub) do c.subOf[math.floor(key / SUB_STEP)] = true end
    end
    c.min, c.max = f.ilvlMin, f.ilvlMax
    if f.name and f.name ~= "" then c.name = f.name:lower() end
    if c.min or c.max or c.name then any = true end
    return any and c or nil
end

local function Matches(c, item)
    local cls = item.classID
    if c.class and not c.class[cls] then return false end
    if c.sub and c.subOf[cls] and not c.sub[cls * SUB_STEP + (item.subClassID or -1)] then
        return false
    end
    if c.quality and not c.quality[item.quality] then return false end
    if c.slot and not c.slot[Slot(item.id)] then return false end
    if c.min or c.max then
        local IL = ns.ItemLevel
        local lvl = IL and IL.Get(item)
        if not lvl or (c.min and lvl < c.min) or (c.max and lvl > c.max) then return false end
    end
    if c.name then
        local n = Name(item.id)
        if not n or not n:find(c.name, 1, true) then return false end
    end
    return true
end

local function Register(catID)
    if registered[catID] then return end
    registered[catID] = true
    -- Départage stable entre filtres : ordre de création.
    local n = tonumber(catID:match("%d+")) or 0
    ns.RegisterRule({
        category = catID, priority = PRIORITY + n / 10000,
        match = function(item)
            local c = compiled[catID]
            return c ~= nil and Matches(c, item)
        end,
    })
end

local function Unregister(catID)
    if not registered[catID] then return end
    registered[catID] = nil
    ns.UnregisterRule(catID)
end

-- Purge les critères vides, recompile, relance le classement.
local function Commit(catID)
    local store = Store()
    local f = store[catID]
    if f then
        for _, k in ipairs(SETS) do
            if f[k] and not next(f[k]) then f[k] = nil end
        end
        if f.name == "" then f.name = nil end
        if not next(f) then
            store[catID] = nil
            f = nil
        end
    end
    compiled[catID] = f and Compile(f) or nil
    if f then Register(catID) else Unregister(catID) end
    ns.Fire("CATEGORIES_CHANGED")
end

-- Nombre de critères actifs (type, emplacement, qualité, niveau, nom).
function ns.Filter.Count(catID)
    local c = compiled[catID]
    if not c then return 0 end
    local n = (c.min or c.max) and 1 or 0
    if c.name then n = n + 1 end
    for _, k in ipairs({ "class", "slot", "quality" }) do
        if c[k] then n = n + 1 end
    end
    return n
end

-- Filtre d'une catégorie perso (lecture seule) ou nil.
function ns.Filter.Get(catID)
    return Store()[catID]
end

local function Editable(catID)
    local def = ns.GetCategory(catID)
    return def and def.custom
end

local function Edit(catID)
    local store = Store()
    local f = store[catID]
    if not f then
        f = {}
        store[catID] = f
    end
    return f
end

-- field : class | sub | slot | quality.
function ns.Filter.Toggle(catID, field, key)
    if not Editable(catID) then return end
    local f = Edit(catID)
    local set = f[field]
    if not set then
        set = {}
        f[field] = set
    end
    local on = not set[key]
    set[key] = on or nil

    -- Type décoché : ses sous-types ne comptent plus.
    if field == "class" and not on and f.sub then
        for k in pairs(f.sub) do
            if math.floor(k / SUB_STEP) == key then f.sub[k] = nil end
        end
    end
    Commit(catID)
end

function ns.Filter.SubKey(classID, subClassID)
    return classID * SUB_STEP + subClassID
end

-- which : "ilvlMin" | "ilvlMax" ; value nil = sans borne.
function ns.Filter.SetRange(catID, which, value)
    if not Editable(catID) then return end
    Edit(catID)[which] = value
    Commit(catID)
end

function ns.Filter.SetName(catID, text)
    if not Editable(catID) then return end
    Edit(catID).name = strtrim(text or "")
    Commit(catID)
end

-- Remplace tout le filtre depuis une table non fiable (import) : seuls les
-- champs connus et bien typés sont gardés.
function ns.Filter.Set(catID, src)
    if not Editable(catID) or type(src) ~= "table" then return end
    local f = {}
    for _, k in ipairs(SETS) do
        local set = type(src[k]) == "table" and src[k]
        if set then
            f[k] = {}
            for key, on in pairs(set) do
                local ok = on == true and (k == "slot"
                    and type(key) == "string" and key:match("^INVTYPE_%u+$")
                    or type(key) == "number")
                if ok then f[k][key] = true end
            end
        end
    end
    for _, which in ipairs({ "ilvlMin", "ilvlMax" }) do
        local v = src[which]
        if type(v) == "number" and v >= 0 and v <= MAX_ILVL then f[which] = math.floor(v) end
    end
    if type(src.name) == "string" and #src.name <= MAX_NAME then f.name = strtrim(src.name) end
    Store()[catID] = f
    Commit(catID)
end

function ns.Filter.Clear(catID)
    if not Store()[catID] then return end
    Store()[catID] = nil
    Commit(catID)
end

-- Catégorie supprimée : son filtre disparaît (Custom relance le classement).
ns.On("CATEGORY_REMOVED", function(catID)
    Store()[catID] = nil
    compiled[catID] = nil
    Unregister(catID)
end)

for catID, f in pairs(Store()) do
    if Editable(catID) then
        compiled[catID] = Compile(f)
        Register(catID)
    end
end
