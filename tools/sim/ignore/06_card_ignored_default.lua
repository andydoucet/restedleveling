-- render: --case v112
-- Ignore 06 (1.4): the card of an ignored character (Le Bankken): the IGNORED chip and Stop ignoring.
RestedLevelingDB.hidden["N:Le Bankken@?"], RestedLevelingDB.hidden["N:Amdo Rhen@?"] = true, true   -- the bank alt on #3, and one parked
SlashCmdList.RESTEDLEVELING("")
C_Timer.After(1, function()
	local r = RestedLevelingMain.roster
	r:GetScript("OnMouseWheel")(r, -10)
	for _, row in ipairs(r.rows) do
		if row:IsShown() and row.data and row.data.c.full == "Le Bankken" then RLClick(row) end
	end
	C_Timer.After(1, function() RLCrop(RestedLevelingCard) end)
end)
