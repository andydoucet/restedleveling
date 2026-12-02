-- render: --case v112
-- Ignore 05 (1.4): right-click on a roster row (Le Nette, the first row under the hero): Ignore Le Nette / Open
-- details. The sim has no pointer over the menu, so its 2 s "pointer left" close is switched off for the shot.
SlashCmdList.RESTEDLEVELING("")
C_Timer.After(1, function()
	RLClick(RestedLevelingMain.roster.rows[2], "RightButton")
	RestedLevelingCharMenu:SetScript("OnUpdate", nil)
	C_Timer.After(1, function() RLCrop(RestedLevelingMain, RestedLevelingCharMenu) end)
end)
