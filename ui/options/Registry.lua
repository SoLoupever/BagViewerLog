local addonName, ns = ...

-- Registres du menu Paramètres.
-- Options (interrupteurs de l'onglet Général) :
--   def = { id, order, labelKey, descKey, get = function() -> bool, set = function(bool),
--           preview = function(box) (optionnel : dessine l'aperçu dans la case) }.
-- Pages (onglets) :
--   def = { id, order, labelKey, height = number | function() -> number,
--           build = function(page) } ; build est appelé à la première ouverture,
--   page est dimensionnée (largeur du menu x height).

local options, sortedOptions = {}, nil
local pages, sortedPages = {}, nil

local function ByOrder(a, b) return a.order < b.order end

function ns.UI.RegisterOption(def)
    options[#options + 1] = def
    sortedOptions = nil
end

function ns.UI.GetOptions()
    if not sortedOptions then
        sortedOptions = {}
        for i = 1, #options do sortedOptions[i] = options[i] end
        table.sort(sortedOptions, ByOrder)
    end
    return sortedOptions
end

function ns.UI.RegisterOptionsPage(def)
    pages[#pages + 1] = def
    sortedPages = nil
end

function ns.UI.GetOptionsPages()
    if not sortedPages then
        sortedPages = {}
        for i = 1, #pages do sortedPages[i] = pages[i] end
        table.sort(sortedPages, ByOrder)
    end
    return sortedPages
end
