-- render: --case v112
-- Ignore 08 (1.4): logged into an ignored character (Le Jette, as a bank alt): NOW PLAYING says Ignored in muted
-- words, not a red NOT RESTING.
RestedLevelingDB.hidden["N:Le Jette@?"] = true
SlashCmdList.RESTEDLEVELING("")
C_Timer.After(2, function() RLCrop(RestedLevelingMain) end)
