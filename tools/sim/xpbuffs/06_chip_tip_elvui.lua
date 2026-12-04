-- render: --case x150
-- XP buffs 06 (ElvUI, WC3): hovering NOW PLAYING's XP tag: each buff with its bonus and time left, soonest end first.
SlashCmdList.WC3THEME("wc3")
RLBuffs()
for _, f in ipairs({ UIParent:GetChildren() }) do if f.timer and f:IsShown() then f:Hide() end end   -- login's bag-ready toast
SlashCmdList.RESTEDLEVELING("")
local chip = RestedLevelingMain.current.xp
chip:GetScript("OnEnter")(chip)
C_Timer.After(2, function() RLCrop(RestedLevelingMain.current, GameTooltip) end)
