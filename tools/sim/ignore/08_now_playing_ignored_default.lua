-- render: --case v112
-- Ignore 08 (1.4): logged into an ignored character (Le Jette, as a bank alt): NOW PLAYING says Ignored in muted
-- words, not a red NOT RESTING, and the plan says "log out here", not "hearth to an inn".
for key, c in pairs(RestedLevelingDB.chars) do if c.full == "Le Jette" then RestedLevelingDB.hidden[key] = true end end
SlashCmdList.RESTEDLEVELING("")
C_Timer.After(2, function() RLCrop(RestedLevelingMain) end)
