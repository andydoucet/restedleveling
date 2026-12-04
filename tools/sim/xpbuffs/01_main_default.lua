-- render: --case x150
-- XP buffs 01 (1.5): the main window on the timeline (Tue 24 Nov, running into December: "Dec 1", "Wed 2 Dec"), with
-- the tie-break end labels and the RESTED heading; NOW PLAYING carries the XP buff tag "+8% XP · 1h 12m".
RLBuffs()
for _, f in ipairs({ UIParent:GetChildren() }) do if f.timer and f:IsShown() then f:Hide() end end   -- login's bag-ready toast
SlashCmdList.RESTEDLEVELING("")
C_Timer.After(2, function() RLCrop(RestedLevelingMain) end)
