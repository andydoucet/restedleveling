-- render: --case v112
-- Ignore 02 (1.4): the same two ignored, folded away: the IGNORED · 2 heading is the last row.
RestedLevelingDB.hidden["N:Le Bankken@?"], RestedLevelingDB.hidden["N:Amdo Rhen@?"] = true, true   -- the bank alt on #3, and one parked
RestedLevelingDB.opts.ignoredCollapsed = true
SlashCmdList.RESTEDLEVELING("")
C_Timer.After(2, function() RLCrop(RestedLevelingMain) end)
