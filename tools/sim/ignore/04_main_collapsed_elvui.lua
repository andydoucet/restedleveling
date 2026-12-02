-- render: --case v112
-- Ignore 04 (1.4): two ignored and folded, ElvUI + WC3.
RestedLevelingDB.hidden["N:Le Bankken@?"], RestedLevelingDB.hidden["N:Amdo Rhen@?"] = true, true   -- the bank alt on #3, and one parked
RestedLevelingDB.opts.ignoredCollapsed = true
SlashCmdList.WC3THEME("wc3")
SlashCmdList.RESTEDLEVELING("")
C_Timer.After(2, function() RLCrop(RestedLevelingMain) end)
