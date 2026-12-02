-- render: --case v112
-- Ignore 03 (1.4): two ignored, ElvUI + WC3, scrolled to the end.
RestedLevelingDB.hidden["N:Le Bankken@?"], RestedLevelingDB.hidden["N:Amdo Rhen@?"] = true, true   -- the bank alt on #3, and one parked
SlashCmdList.WC3THEME("wc3")
SlashCmdList.RESTEDLEVELING("")
local r = RestedLevelingMain.roster
r:GetScript("OnMouseWheel")(r, -10)
C_Timer.After(2, function() RLCrop(RestedLevelingMain) end)
