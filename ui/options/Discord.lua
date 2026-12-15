local addonName, ns = ...

-- Option : lien Discord (carte avec bouton, sans interrupteur).

ns.UI.RegisterOption({
    id = "discord", order = 2,
    labelKey = "OPT_DISCORD", descKey = "OPT_DISCORD_DESC",
    actionKey = "OPT_DISCORD_BTN",
    action = function() ns.UI.DiscordDialog.Show() end,
})
