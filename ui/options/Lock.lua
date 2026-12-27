local addonName, ns = ...

-- Option : verrouillage d'objets.

ns.UI.RegisterOption({
    id = "lock", order = 2,
    labelKey = "OPT_LOCK", descKey = "OPT_LOCK_DESC",
    get = ns.Lock.IsEnabled,
    set = ns.Lock.SetEnabled,
})
