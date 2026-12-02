-- render: --case v112
-- Ignore 01 (1.4): two ignored (Le Bankken, Amdo Rhen), Default style, the list scrolled to its end: max level gone
-- (none here), then IGNORED · 2 and the two greyed rows.
RestedLevelingDB.hidden["N:Le Bankken@?"], RestedLevelingDB.hidden["N:Amdo Rhen@?"] = true, true   -- the bank alt on #3, and one parked
SlashCmdList.RESTEDLEVELING("")
local r = RestedLevelingMain.roster
r:GetScript("OnMouseWheel")(r, -10)
C_Timer.After(2, function() RLCrop(RestedLevelingMain) end)
