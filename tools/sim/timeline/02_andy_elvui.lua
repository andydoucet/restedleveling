-- render: --case t142
-- Timeline 02: the same roster under ElvUI with the WC3 "Gatewood" skin, scrolled one lane so the character logged out
-- in the wild (red, "Not resting · log in and hearth") is in view.
SlashCmdList.WC3THEME("wc3")
SlashCmdList.RESTEDLEVELING("")
local tl = RestedLevelingMain.timeline
tl:GetScript("OnMouseWheel")(tl, -1)
C_Timer.After(2, function() RLCrop(RestedLevelingMain) end)
