-- Rested Leveling: the main window. #1 PLAY NEXT hero card, the current-character strip, then the rest, best first.
-- Opens with /rlvl, the minimap button or a datatext click. Esc closes it.

local _, ns = ...
local St, Wg, Wd = ns.Style, ns.Widgets, ns.Words
local Main = {}
ns.Main = Main

-- The list shows VISIBLE rows (or timeline lanes) and scrolls for the rest: the window is one fixed height whatever the
-- roster size (Andy, 1.3.1: "I want the window to stay the same size and have it be able to just scroll the list").
Main.W, Main.VISIBLE = 776, 5
local PAD = 20   -- inside the frame band
local TOP = 56   -- below the title rail and its rule (or the host skin's title band)

-- The legend uses the chips' own icons and words, so it explains them.
local function legend(parent)
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(420, 16)
	f.parts = {}
	local prev
	for _, state in ipairs({ "full", "near", "resting", "outside" }) do   -- each item follows the last one's text
		local s = St.STATE[state]
		local icon = f:CreateTexture(nil, "ARTWORK", nil, 1)   -- a dot in the state colour: the chips carry the icons
		St.Paint(icon, "pip_" .. state)
		icon:SetSize(10, 10)
		local ring = f:CreateTexture(nil, "ARTWORK")   -- a dark ring, so yellow and orange part on the band
		St.Paint(ring, "disc_dark")
		ring:SetSize(13, 13)
		ring:SetPoint("CENTER", icon)
		if prev then icon:SetPoint("LEFT", prev, "RIGHT", 14, 0) else icon:SetPoint("LEFT", 0, 0) end
		local t = Wg.Text(f, "small", nil, 13)
		t:SetPoint("LEFT", icon, "RIGHT", 4, 0)
		t:SetTextColor(s.r, s.g, s.b)   -- the same hue as the dot and the chip
		f.parts[state] = t
		prev = t
	end
	return f
end

local FOOT = St.FOOT + 14   -- the footer has room above and below it
local function chromeH(f, listH) return TOP + f.heroH + 8 + f.curH + 36 + listH + 8 + FOOT end
-- The window's one height: the full hero card and VISIBLE rows.
function Main.Height(f) return TOP + f.fullHeroH + 8 + f.curH + 36 + Main.VISIBLE * ns.Roster.ROW_H + 8 + FOOT end

function Main.Create()
	if Main.frame then return Main.frame end
	St.Ensure()
	local ok, f = pcall(CreateFrame, "Frame", "RestedLevelingMain", UIParent, St.WindowTemplate())
	if not ok or not f then
		f = CreateFrame("Frame", "RestedLevelingMain", UIParent, "BackdropTemplate")
		St.Panel(f, "card")
	end
	f.heroH, f.curH = 272, 62   -- room for the waste line clear of the plan strip
	f.fullHeroH = f.heroH
	f:SetSize(Main.W, chromeH(f, Main.VISIBLE * ns.Roster.ROW_H))
	f:SetPoint("CENTER", -160, 10)
	f:SetFrameStrata("HIGH")
	f:SetToplevel(true)
	f:SetMovable(true)
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	St.Window(f, "Rested Leveling")
	tinsert(UISpecialFrames, "RestedLevelingMain")

	St.Scale(f)
	Main.TitleButtons(f, "chevron_up")

	local inner = Main.W - PAD * 2
	f.hero = ns.Hero.Create(f, inner, f.heroH)
	f.hero:SetPoint("TOPLEFT", PAD, -TOP)
	f.current = ns.Current.Create(f, inner, f.curH)
	f.current:SetPoint("TOPLEFT", f.hero, "BOTTOMLEFT", 0, -8)

	f.headerBtn = CreateFrame("Frame", nil, f)
	f.headerBtn:SetSize(76, 20)
	f.headerBtn:SetPoint("TOPLEFT", f.current, "BOTTOMLEFT", 4 + Wg.COL.text, -9)   -- on the rows' name column
	f.header = Wg.Text(f.headerBtn, "label", nil, 11)   -- section labels are quiet; cream is for the #1
	f.header:SetPoint("LEFT")
	f.header:SetText("NEXT BEST")
	St.Color(f.header, St.MUTED)
	f.headerBtn:EnableMouse(true)
	f.headerBtn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("How the order works")
		GameTooltip:AddLine("Full first, the one full longest on top (its rest is being wasted). Then nearly full by %, "
			.. "then by levels of double XP banked, then empty. Max level comes last, and the characters you ignore "
			.. "sit under their own heading at the very bottom.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	f.headerBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
	-- The list's header band (both styles): NEXT BEST, the legend and STATE sit on it, so nothing floats.
	f.band = f:CreateTexture(nil, "BORDER")
	St.Paint(f.band, "sw_band")
	f.band:SetHeight(22)
	f.band:SetPoint("TOP", f.current, "BOTTOM", 0, -8)
	if St.HostFrame() then   -- under a host skin, cream section titles like its Options window
		St.Font(f.header, "name", 13)
		St.Color(f.header, St.CREAM)
	end
	f.legend = legend(f)
	f.legend:SetPoint("LEFT", f.headerBtn, "RIGHT", 10, 0)

	f.list = CreateFrame("Frame", nil, f, "BackdropTemplate")
	f.list:SetPoint("TOPLEFT", f.current, "BOTTOMLEFT", 0, -36)
	-- The Well Rested column says what its moons are.
	f.moonHead = CreateFrame("Frame", nil, f)
	f.moonHead:SetSize(Wg.CHIP_W, 18)   -- centred over the chip column
	f.moonHead:SetPoint("LEFT", f.list, "LEFT", 4 + Wg.COL.chip, 0)
	f.moonHead:SetPoint("TOP", f.headerBtn, "TOP", 0, 0)   -- on NEXT BEST's line
	f.moonLabel = Wg.Text(f.moonHead, "label", nil, 11)
	f.moonLabel:SetPoint("CENTER")
	f.moonLabel:SetText("STATE")   -- the moons explain themselves on hover
	St.Color(f.moonLabel, St.MUTED)
	f.moonHead:EnableMouse(true)
	f.moonHead:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine("Rest bonus: the Well Rested Legacy perk")
		GameTooltip:AddLine("Each row's tooltip and character card show its tier, up to 5. Each tier fills rest 4% faster "
			.. "and raises the cap 4%. It does not change the order.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	f.moonHead:SetScript("OnLeave", function() GameTooltip:Hide() end)
	f.list:SetSize(inner, Main.VISIBLE * ns.Roster.ROW_H + 8)
	f.band:SetPoint("LEFT", f.list, "LEFT", 0, 0)   -- exactly the list's width
	f.band:SetPoint("RIGHT", f.list, "RIGHT", 0, 0)
	St.Panel(f.list, "inset")
	f.roster = ns.Roster.Create(f.list, inner - 6, Main.VISIBLE)   -- its scrollbar 1 px inside the well's right edge
	f.roster:SetPoint("TOPLEFT", 4, -4)
	f.timeline = ns.Timeline.Create(f.list, inner - 6)
	f.timeline:SetPoint("TOPLEFT", 4, -4)
	-- The band's view tabs, on its right end: ROSTER | TIMELINE (when each character is full).
	f.tabs = {}
	local prevTab
	for _, v in ipairs({ { "timeline", "TIMELINE" }, { "roster", "ROSTER" } }) do   -- laid out right to left
		local b = CreateFrame("Button", nil, f)
		b:SetSize(76, 20)
		if prevTab then b:SetPoint("RIGHT", prevTab, "LEFT", -6, 0) else b:SetPoint("RIGHT", f.list, "RIGHT", -10, 0) end
		b:SetPoint("TOP", f.headerBtn, "TOP", 0, 0)
		b.text = Wg.Text(b, "label", nil, 12)
		b.text:SetPoint("CENTER")
		b.text:SetText(v[2])
		b:SetSize(math.max(64, b.text:GetStringWidth() + 16), 24)   -- a real target, not a text link
		b.line = b:CreateTexture(nil, "OVERLAY")
		b.line:SetColorTexture(1, 0.84, 0.45, 1)
		b.line:SetPoint("BOTTOMLEFT", 6, -1)
		b.line:SetPoint("BOTTOMRIGHT", -6, -1)
		b.line:SetHeight(2)
		b.view = v[1]
		b:SetScript("OnClick", function(self) ns.Timeline.SetView(self.view) end)
		f.tabs[#f.tabs + 1] = b
		prevTab = b
	end

	-- The footer's link field (the guide has its own while it shows): status, Link account... / Unlink, and the
	-- inline name field in place.
	f.link = ns.Link.Create(f, Main.W - PAD * 2 - 236)
	f.link:SetPoint("BOTTOMLEFT", PAD, 19)   -- the window's one left edge (hero, NOW PLAYING, roster)
	f.greyCheck = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
	f.greyCheck:SetSize(24, 24)
	f.greyCheck:SetPoint("BOTTOMRIGHT", -210, 20)
	St.Check(f.greyCheck)
	f.greyLabel = Wg.Text(f, "small", nil, 13)
	f.greyLabel:SetPoint("LEFT", f.greyCheck, "RIGHT", 2, 0)
	f.greyLabel:SetText("Show max level characters")
	St.Color(f.greyLabel, St.SECOND)
	f.greyCheck:SetScript("OnClick", function(self)
		ns.DB().opts.showGrey = self:GetChecked() and true or false
		Main.Refresh()
	end)

	-- Whose characters to show, when more than one account is in the roster: click for the next choice.
	f.acctBtn = St.MakeButton(f, 120, "All accounts", false, St.HostFrame() and 22 or 24)
	f.acctBtn:SetPoint("RIGHT", f.greyCheck, "LEFT", -12, 0)
	f.acctBtn:SetScript("OnClick", function(self)
		local choices, at = ns.Options.AccountChoices(), 1
		local cur = ns.AccountFilter() and ns.DB().opts.accounts or nil
		for i, c in ipairs(choices) do if c[1] == cur then at = i end end
		ns.Options.SetAccounts(choices[at % #choices + 1][1])
		Main.AccountTip(self)
	end)
	f.acctBtn:SetScript("OnEnter", function(self) Main.AccountTip(self) end)
	f.acctBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

	f:SetScript("OnShow", function()   -- opened: both lists from the top
		f.roster.offset, f.timeline.offset = 0, 0
		Main.Refresh()
	end)
	f:HookScript("OnHide", function() ns.Menu.Hide() end)   -- its right-click menu goes with it
	Main.frame = f
	f:Hide()
	return f
end

-- The title bar's controls, right to left: X, the cog (settings; right-click: unlock or lock the notifications) and
-- the chevron (up: into compact mode; down, on the compact bar: back to this window). Shared with the compact bar.
function Main.TitleButtons(f, chevron)
	f.cogBtn = St.AddTitleButton(f, "cog", "Settings", function()
		return ns.Move.Active() and "Right-click: lock the notifications" or "Right-click: unlock the notifications to move them"
	end)
	f.cogBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	f.cogBtn:SetScript("OnClick", function(_, button)
		GameTooltip:Hide()   -- its right-click line is stale now; the next hover shows the new state
		if button == "RightButton" then ns.Move.Toggle() else ns.Settings.Toggle() end
	end)
	local up = chevron == "chevron_up"
	f.compactBtn = St.AddTitleButton(f, chevron, up and "Compact mode" or "Expand",
		up and "One line of state pips" or "Back to the full window")
	f.compactBtn:SetScript("OnClick", function()
		if up then ns.Compact.Toggle(true) else ns.Compact.Toggle(false); ns.ToggleMain() end
	end)
end

function Main.AccountTip(owner)
	GameTooltip:SetOwner(owner, "ANCHOR_TOP")
	GameTooltip:AddLine("Show accounts")
	local cur = ns.AccountFilterLabel()
	for _, c in ipairs(ns.Options.AccountChoices()) do
		local on = c[2] == cur
		GameTooltip:AddLine((on and "> " or "   ") .. c[2], on and 1 or 0.8, on and 0.82 or 0.8, on and 0 or 0.8)
	end
	GameTooltip:AddLine("Click for the next one. Hidden accounts leave the hero, the roster, compact mode and the datatext.",
		0.8, 0.8, 0.8, true)
	GameTooltip:Show()
end

function Main.Refresh()
	local f = Main.frame
	if not f or not f:IsShown() then return end
	local now = time()
	local rows = ns.Rows()
	local hero = rows[1]
	if hero and hero.group >= 5 then hero = nil end
	-- Nothing banked anywhere: the hero shows who fills first instead of sending you to a 0.0.
	local empty = Wd.NothingBanked(hero)
	if empty then hero = Wd.FillsFirst(rows) or hero end
	ns.Hero.Update(f.hero, hero, now, ns.Me(), rows, empty)
	f.heroH = hero and f.fullHeroH or (f.fullHeroH - 50)   -- the welcome card has no action bar
	f.hero:SetHeight(f.heroH)
	ns.Current.Update(f.current)
	local others = {}
	for _, r in ipairs(rows) do if r ~= hero then others[#others + 1] = r end end
	local list = ns.Roster.List(others, ns.DB().opts.ignoredCollapsed)   -- then IGNORED · N and the ignored characters
	-- Numbered in sort order: from 2 under a #1 hero, from 1 when the hero is the one that fills first (not rows[1]).
	ns.Roster.Update(f.roster, list, now, (hero and hero == rows[1]) and 2 or 1)
	-- One window height whatever the roster: VISIBLE rows, blank slots under a short list, a scrollbar for a long one.
	-- The welcome card is shorter than the hero (no action bar); the list well takes up the difference.
	local winH = Main.Height(f)
	local listH = winH - chromeH(f, 0)
	f.list:SetHeight(listH + 8)
	f:SetHeight(winH)
	local n = { full = 0, near = 0, resting = 0, outside = 0 }
	for _, r in ipairs(rows) do if r.group < 5 and n[r.state] then n[r.state] = n[r.state] + 1 end end
	for state, t in pairs(f.legend.parts) do t:SetText(n[state] .. " " .. St.STATE[state].word:lower()) end
	local timeline = ns.Timeline.View() == "timeline" and #rows > 0
	f.roster:SetShown(not timeline)
	f.timeline:SetShown(timeline)
	if timeline then ns.Timeline.Update(f.timeline, rows, now, listH) end
	for _, b in ipairs(f.tabs) do
		local on = (b.view == "timeline") == timeline
		b:SetShown(#rows > 0)
		if on then St.Color(b.text, St.CREAM) else St.Color(b.text, St.MUTED) end
		b.line:SetShown(on)
	end
	f.legend:SetShown(#rows > 0 and not timeline)
	f.moonHead:SetShown(false)   -- the view tabs own the band's right end; the chips name their states
	f.header:SetText(#rows == 0 and "GETTING STARTED" or (timeline and ns.Timeline.Header(rows, now) or "NEXT BEST"))
	f.link:SetShown(not f.roster.guide:IsShown())
	ns.Link.Refresh(f.link, now)
	local multi = #ns.Accounts() > 1
	f.acctBtn:SetShown(multi)
	if multi then f.acctBtn:SetLabel(ns.AccountFilterLabel()) end   -- our buttons draw their text in b.label
	ns.Link.SetWidth(f.link, Main.W - PAD * 2 - 236 - (multi and 140 or 0))
	f.greyCheck:SetChecked(ns.DB().opts.showGrey ~= false)
	f.greyCheck:SetShown(#rows > 0)   -- first run: nothing to filter yet
	f.greyLabel:SetShown(#rows > 0)
end

-- /rlvl and the minimap button's left-click: the window, or in compact mode the compact bar (its chevron expands).
function ns.ToggleMain()
	if ns.Compact and ns.DB().opts.compact then
		local c = ns.Compact.Create()
		if c:IsShown() then c:Hide() else ns.Compact.Toggle(true) end   -- hidden, not left: compact mode stays on
		return
	end
	local f = Main.Create()
	f:SetShown(not f:IsShown())
end

ns.RegisterCallback(Main, "ROSTER_CHANGED", function() Main.Refresh() end)
ns.RegisterCallback(Main, "TICK", function() Main.Refresh() end)
ns.RegisterCallback(Main, "SESSION_CHANGED", function() Main.Refresh() end)
ns.RegisterCallback(Main, "GAME_EVENT", function() if Main.frame and Main.frame:IsShown() then ns.Current.Update(Main.frame.current) end end)
ns.RegisterCallback(Main, "XPBUFFS_CHANGED", function() if Main.frame and Main.frame:IsShown() then ns.Current.Update(Main.frame.current) end end)
