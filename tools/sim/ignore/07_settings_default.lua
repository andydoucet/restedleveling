-- render: --case v112
-- Ignore 07 (1.4): the Settings window's IGNORED CHARACTERS section, each with Stop ignoring.
RestedLevelingDB.hidden["N:Le Bankken@?"], RestedLevelingDB.hidden["N:Amdo Rhen@?"] = true, true   -- the bank alt on #3, and one parked
SlashCmdList.RESTEDLEVELING("options")
C_Timer.After(2, function() RLCrop(RestedLevelingSettings) end)
