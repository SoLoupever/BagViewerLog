local addonName, ns = ...

-- Ensembles d'équipement (C_EquipmentSet) : une sous-catégorie d'"equipment"
-- par ensemble, affichée sous le nom donné par le joueur.

local BASE_ORDER = 21   -- entre equipment (20) et weapon (22)

local registered = {}   -- ids de catégories actuellement enregistrés
local itemSet = {}      -- itemID -> setID (le premier ensemble l'emporte)

local function Sync()
    for i = 1, #registered do ns.UnregisterCategory(registered[i]) end
    wipe(registered)
    wipe(itemSet)

    for i, setID in ipairs(C_EquipmentSet.GetEquipmentSetIDs()) do
        local name = C_EquipmentSet.GetEquipmentSetInfo(setID)
        if name then
            local ids = C_EquipmentSet.GetItemIDs(setID)
            if ids then
                -- Valeurs 0 / 1 : emplacement vide ou ignoré.
                for _, id in pairs(ids) do
                    if id > 1 and not itemSet[id] then itemSet[id] = setID end
                end
            end

            local catID = "equipset" .. setID
            registered[#registered + 1] = catID
            ns.RegisterCategory({
                id = catID, label = name, order = BASE_ORDER + i / 100, priority = 55,
                parent = "equipment", noBulk = true,
                match = function(item) return itemSet[item.id] == setID end,
            })
        end
    end
    ns.Fire("CATEGORIES_CHANGED")
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("EQUIPMENT_SETS_CHANGED")
frame:SetScript("OnEvent", Sync)
