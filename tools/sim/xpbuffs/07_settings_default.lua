-- render: --case x150
-- XP buffs 07: Settings > Alerts with the two new switches and the "XP buff warning" minutes slider under the
-- low-rest one.
for _, f in ipairs({ UIParent:GetChildren() }) do if f.timer and f:IsShown() then f:Hide() end end   -- login's bag-ready toast
SlashCmdList.RESTEDLEVELING("")
RestedLevelingMain:Hide()
SlashCmdList.RESTEDLEVELING("options")
C_Timer.After(2, function() RLCrop(RestedLevelingSettings) end)
