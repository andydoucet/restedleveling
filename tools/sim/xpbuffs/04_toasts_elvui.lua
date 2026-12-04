-- render: --case x150
-- XP buffs 04: the two new toasts under ElvUI with the WC3 skin (see 03).
SlashCmdList.WC3THEME("wc3")
SlashCmdList.RESTEDLEVELING("")   -- built (and skinned) for the ElvUI check, then out of the way
RestedLevelingMain:Hide()
for _, f in ipairs({ UIParent:GetChildren() }) do if f.timer and f:IsShown() then f:Hide() end end   -- login's toasts
local now = GetTime()
RLXP[1] = { id = 900001, name = "Hearty Feast", icon = "Interface\\Icons\\Spell_Misc_Food", duration = 3600,
	expires = now + 290, desc = "Experience gained from killing monsters increased by 5% for 1 hour." }
RLXP[2] = { id = 429959, name = "Well-Rested", icon = "Interface\\Icons\\INV_Misc_Bag_08", duration = 7200, expires = now + 600 }
FireEvent("UNIT_AURA", "player")
RLXP[2] = nil
FireEvent("UNIT_AURA", "player")
C_Timer.After(3, function()
	local shown = {}
	for _, f in ipairs({ UIParent:GetChildren() }) do
		if f.timer and f:IsShown() then f:SetScript("OnUpdate", nil) f:SetAlpha(1) shown[#shown + 1] = f end
	end
	C_Timer.After(0.3, function() RLCrop(unpack(shown)) end)
end)
