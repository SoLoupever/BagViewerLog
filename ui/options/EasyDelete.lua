local addonName, ns = ...

-- Option : suppression facile.

ns.UI.RegisterOption({
    id = "easyDelete", order = 3,
    labelKey = "OPT_EASY_DELETE", descKey = "OPT_EASY_DELETE_DESC",
    get = ns.EasyDelete.IsEnabled,
    set = ns.EasyDelete.SetEnabled,
})
