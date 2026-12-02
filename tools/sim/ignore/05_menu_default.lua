-- render: --case v112
-- Ignore 05 (1.4): right-click on a roster row (Le Nette, the second row): Ignore Le Nette / Open details.
SlashCmdList.RESTEDLEVELING("")
C_Timer.After(1, function()
	RLClick(RestedLevelingMain.roster.rows[1], "RightButton")
	C_Timer.After(1, function() RLCrop(RestedLevelingMain, RestedLevelingCharMenu) end)
end)
