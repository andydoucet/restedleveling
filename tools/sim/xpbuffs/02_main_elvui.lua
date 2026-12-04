-- render: --case x150
-- XP buffs 02: the same under ElvUI with the WC3 "Gatewood" skin.
SlashCmdList.WC3THEME("wc3")
RLBuffs()
for _, f in ipairs({ UIParent:GetChildren() }) do if f.timer and f:IsShown() then f:Hide() end end   -- login's bag-ready toast
SlashCmdList.RESTEDLEVELING("")
C_Timer.After(2, function() RLCrop(RestedLevelingMain) end)
