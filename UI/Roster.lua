-- Rested Leveling: the roster list under the hero card ("NEXT BEST"), one row per character, best to play first.

local _, ns = ...
local St, Wg, Wd, U = ns.Style, ns.Widgets, ns.Words, ns.Util
local R = {}
ns.Roster = R

R.ROW_H = 62   -- rows grow rather than squeeze their second line (13 px meta)

local function rowTooltip(row)
	local r = row.data
	if not r then return end
	local c, p, now = r.c, r.p, time()
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	GameTooltip:AddLine(St.ClassText(c.class, c.full or "?"))
	local s = St.STATE[r.state] or St.STATE.max
	GameTooltip:AddDoubleLine("|T" .. s.icon .. ":14|t " .. s.word, Wd.Chip(r), s.r, s.g, s.b, 1, 1, 1)
	if p then
		GameTooltip:AddDoubleLine("Rested", Wd.Levels(p.levels) .. " of double XP", 0.8, 0.8, 0.8, 1, 1, 1)
		GameTooltip:AddDoubleLine("Real time", Wd.RowFull(r, now), 0.8, 0.8, 0.8, 1, 1, 1)
	end
	GameTooltip:AddDoubleLine("Saved at", Wd.Place(c), 0.8, 0.8, 0.8, 1, 1, 1)
	GameTooltip:AddDoubleLine("Last seen", U.Ago(now - (c.t or now)), 0.8, 0.8, 0.8, 1, 1, 1)
	GameTooltip:AddDoubleLine("Rest bonus (moons)", c.ranks and ("tier " .. c.ranks .. " of 5") or "not read yet", 0.8, 0.8, 0.8, 1, 1, 1)
	if c.account then
		local tag = ns.AccountLabel(c.account)
		if c.src == "sync" and c.syncedAt then tag = tag .. ", synced " .. U.Ago(now - c.syncedAt) end
		GameTooltip:AddDoubleLine("Account", tag, 0.8, 0.8, 0.8, 0.7, 0.85, 1)
	end
	if ns.TooltipExtra then ns.TooltipExtra(GameTooltip, c) end
	if r.state == "outside" then GameTooltip:AddLine("Park me: log in, hearth, log out. Fills 4x faster in an inn.", 1, 0.45, 0.3, true) end
	if r.ignored then
		GameTooltip:AddLine("Ignored: never #1, no alerts, not counted.", 0.62, 0.6, 0.56, true)
	elseif ns.Lines then
		GameTooltip:AddLine("\"" .. ns.Lines.Short(r) .. "\"", 0.95, 0.89, 0.77, true)
	end
	GameTooltip:AddLine("Click for the character card.", 0.5, 0.5, 0.5)
	GameTooltip:AddLine(r.ignored and "Right-click: stop ignoring" or "Right-click: ignore", 0.5, 0.5, 0.5)
	GameTooltip:Show()
end

local WHITE = "Interface\\Buttons\\WHITE8X8"
local function tex(f, layer, sub)
	local t = f:CreateTexture(nil, layer, nil, sub)
	t:SetTexture(WHITE)
	return t
end

-- Columns: rank | portrait | name + sub | bar + time | state chip with the Well Rested moons under it.
local COL = Wg.COL

local function createRow(parent, w)
	local f = CreateFrame("Button", nil, parent)
	f:SetSize(w, R.ROW_H - 2)
	f.base = tex(f, "BACKGROUND", 0)
	f.base:SetAllPoints()
	f.sep = tex(f, "BORDER", 0)   -- one quiet divider between rows
	f.sep:SetPoint("BOTTOMLEFT")
	f.sep:SetPoint("BOTTOMRIGHT")
	f.sep:SetHeight(1)
	St.Paint(f.sep, "sw_div")
	f.hl = tex(f, "HIGHLIGHT", 0)
	f.hl:SetAllPoints()
	f.hl:SetVertexColor(1, 0.85, 0.45, 0.07)
	f.outline = {}
	for i, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do   -- 1 px bronze outline on hover
		local o = tex(f, "HIGHLIGHT", 1)
		o:SetVertexColor(0.75, 0.58, 0.32, 0.9)
		if side == "TOP" or side == "BOTTOM" then
			o:SetPoint(side .. "LEFT"); o:SetPoint(side .. "RIGHT"); o:SetHeight(1)
		else
			o:SetPoint("TOP" .. side); o:SetPoint("BOTTOM" .. side); o:SetWidth(1)
		end
		f.outline[i] = o
	end
	f.stripe = tex(f, "ARTWORK", 0)
	f.stripe:SetPoint("TOPLEFT")
	f.stripe:SetPoint("BOTTOMLEFT")
	f.stripe:SetWidth(5)   -- the fastest scan cue
	f.sel = {}   -- the row whose card is open: a 1 px gold outline and a 3 px gold bar down the left
	for _, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT", "BAR" }) do
		local o = f:CreateTexture(nil, "OVERLAY", nil, 3)
		St.Paint(o, "sw_gold")
		if side == "TOP" or side == "BOTTOM" then
			o:SetPoint(side .. "LEFT"); o:SetPoint(side .. "RIGHT"); o:SetHeight(1)
		elseif side == "BAR" then
			o:SetPoint("TOPLEFT"); o:SetPoint("BOTTOMLEFT"); o:SetWidth(3)
		else
			o:SetPoint("TOP" .. side); o:SetPoint("BOTTOM" .. side); o:SetWidth(1)
		end
		f.sel[#f.sel + 1] = o
	end
	f.rank = Wg.Text(f, "number", nil, 18)
	f.rank:SetPoint("LEFT", COL.rank, 0)
	f.rank:SetWidth(24)
	f.rank:SetJustifyH("CENTER")
	f.rank:SetTextColor(0.91, 0.79, 0.50)
	f.portrait = Wg.Portrait(f, 44)
	f.portrait:SetPoint("LEFT", COL.portrait, 0)
	f.name = Wg.Text(f, "name", nil, 14)
	f.name:SetPoint("TOPLEFT", COL.text, -12)
	f.name:SetShadowColor(0, 0, 0, 0.9)   -- class colours (shaman blue) stay clear of the state tint
	f.name:SetShadowOffset(1, -1)
	f.acct = Wg.Text(f, "label", nil, 11)   -- "Account 3", only for the other account's characters
	f.acct:SetPoint("LEFT", f.name, "RIGHT", 8, 0)
	f.acct:SetTextColor(0.62, 0.78, 0.95)
	f.sub = Wg.Text(f, "small", nil, 13)
	f.sub:SetPoint("TOPLEFT", f.name, "BOTTOMLEFT", 0, -5)
	St.Color(f.sub, St.SECOND)
	f.bar = Wg.BubbleBar(f, Wg.BAR_W, 13, 30)
	f.bar:SetPoint("TOPLEFT", COL.bar, -12)
	f.value = Wg.Text(f, "number", nil, 14)   -- "92%": its own column, right-aligned, on the bar's line
	f.value:SetPoint("RIGHT", f, "LEFT", COL.value + Wg.VALUE_W, 0)
	f.value:SetPoint("TOP", f.bar, "TOP", 0, 2)
	f.value:SetJustifyH("RIGHT")
	f.time = Wg.Text(f, "small", nil, 13)
	f.time:SetPoint("TOPLEFT", f.bar, "BOTTOMLEFT", 1, -7)
	f.time:SetWidth(COL.value + Wg.VALUE_W - COL.bar)
	St.Color(f.time, St.CREAM)
	f.chip = Wg.Chip(f, 20)
	f.chip:SetPoint("RIGHT", f, "LEFT", COL.chip + Wg.CHIP_W, 0)   -- right-aligned: one right edge even if a word grows it
	f:SetScript("OnEnter", rowTooltip)
	f:SetScript("OnLeave", function() GameTooltip:Hide() end)
	f:RegisterForClicks("LeftButtonUp", "RightButtonUp")   -- right-click: the Ignore menu
	f:SetScript("OnClick", function(self, button)
		if not self.data then return end
		if button == "RightButton" then ns.Menu.Open(self, self.data.key)
		elseif ns.ShowDetail then ns.ShowDetail(self.data.key) end
	end)
	return f
end

-- The heading over the ignored characters, a row of its own in the list (it scrolls with them): "IGNORED · 2" and a
-- rule, with a chevron on the right. Click it to fold the ignored list away or open it again (saved).
local function createDivider(parent, w)
	local f = CreateFrame("Button", nil, parent)
	f:SetSize(w, R.ROW_H - 2)
	f.hl = tex(f, "HIGHLIGHT", 0)
	f.hl:SetAllPoints()
	f.hl:SetVertexColor(1, 0.85, 0.45, 0.05)
	f.label = Wg.Text(f, "label", nil, 12)
	f.label:SetPoint("BOTTOMLEFT", COL.text, 12)   -- on the name column, low in the slot: it heads what follows
	St.Color(f.label, St.MUTED)
	f.hint = Wg.Text(f, "small", nil, 12)
	f.hint:SetPoint("BOTTOMRIGHT", -36, 12)
	St.Color(f.hint, St.MUTED)
	f.chev = f:CreateTexture(nil, "ARTWORK")
	f.chev:SetTexture(St.MEDIA .. "chevron")
	f.chev:SetSize(14, 14)
	f.chev:SetPoint("RIGHT", -14, 0)
	f.chev:SetPoint("BOTTOM", f.hint, "BOTTOM", 0, 0)
	f.chev:SetVertexColor(St.MUTED.r, St.MUTED.g, St.MUTED.b, 1)
	f.rule = tex(f, "ARTWORK", 0)
	St.Paint(f.rule, "sw_div")
	f.rule:SetHeight(1)
	f.rule:SetPoint("LEFT", f.label, "RIGHT", 10, 0)
	f.rule:SetPoint("RIGHT", f.hint, "LEFT", -10, 0)
	f:SetScript("OnClick", function() GameTooltip:Hide() R.ToggleIgnored() end)   -- its click line is stale now
	f:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("Ignored characters")
		GameTooltip:AddLine("Never #1 or next, no alerts, not counted, no timeline lane. Right-click a character to "
			.. "ignore it or stop ignoring it.", 1, 1, 1, true)
		GameTooltip:AddLine(ns.DB().opts.ignoredCollapsed and "Click to show them." or "Click to fold them away.", 0.5, 0.5, 0.5)
		GameTooltip:Show()
	end)
	f:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return f
end

-- Fold the ignored list away, or open it (saved: d.opts.ignoredCollapsed; default open).
function R.ToggleIgnored()
	local o = ns.DB().opts
	o.ignoredCollapsed = (not o.ignoredCollapsed) or nil
	if ns.Main and ns.Main.Refresh then ns.Main.Refresh() end
end

-- The list the roster shows: the rows that count and the max-level ones as they come, then the IGNORED · N heading
-- and, unless folded away, the ignored characters. `rows` is in sort order (ignored last).
function R.List(rows, collapsed)
	local list, ignored = {}, {}
	for _, r in ipairs(rows) do
		if r.ignored then ignored[#ignored + 1] = r else list[#list + 1] = r end
	end
	if #ignored > 0 then
		list[#list + 1] = { divider = true, n = #ignored, collapsed = collapsed and true or false }
		if not collapsed then for _, r in ipairs(ignored) do list[#list + 1] = r end end
	end
	return list
end

-- First run: three steps instead of an empty list.
local STEPS = {
	{ "Interface\\Icons\\INV_Misc_Note_01", "Log each character in once", "Every character you log in and out joins the queue, best rested on top." },
	{ "Interface\\Icons\\INV_Drink_05", "Log out in an inn or a city", "Rest builds 4x faster there. The addon warns you before you log out anywhere else." },
	{ "Interface\\Icons\\INV_Letter_15", "Optional: link your other account", "Same realm and faction, both online. Type a character's name from the other account (or |cffd6b56b/rlvl link <Name>|r)." },
}
function R.Guide(parent, w)
	local g = CreateFrame("Frame", nil, parent)
	g:SetPoint("TOPLEFT", 8, -10)
	g:SetSize(w - 16, 3 * 58 + 54)   -- room for the link field's two-line state under step 3
	for i, step in ipairs(STEPS) do
		local icon = g:CreateTexture(nil, "ARTWORK")
		icon:SetSize(34, 34)
		icon:SetPoint("TOPLEFT", 20, -(i - 1) * 58 - 8)
		icon:SetTexture(step[1])
		icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		local n = Wg.Text(g, "hero", nil, 20)
		n:SetPoint("RIGHT", icon, "LEFT", -6, 0)
		local t = Wg.Text(g, "name", nil, 14)
		t:SetPoint("TOPLEFT", icon, "TOPRIGHT", 12, 0)
		t:SetText(i .. ".  " .. step[2])
		St.Color(t, St.GOLD)
		local d = Wg.Text(g, "body", nil, 12)
		d:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -4)
		d:SetWidth(w - 90)
		d:SetWordWrap(true)
		d:SetText(step[3])
		St.Color(d, St.CREAM)
	end
	g.link = ns.Link.Create(g, w - 90)   -- the inline name field: links in place, no popup
	g.link:SetPoint("TOPLEFT", 66, -(3 * 58) - 18)   -- on the step text's left edge, clear of its second line
	g:Hide()
	return g
end

-- The list: `visible` rows, always that many slots (fewer characters leave the rest blank), and a scrollbar for the
-- rest down its right side. The rows always leave the scrollbar its strip, so the columns never move when it appears;
-- the chips' right edge (COL.chip + CHIP_W) stays inside the narrower row, on NOW PLAYING's.
function R.Create(parent, w, visible)
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(w, visible * R.ROW_H)
	f.rows, f.offset, f.visible = {}, 0, visible
	f.rowW = w - Wg.SCROLL_W - Wg.SCROLL_GAP
	f.dividers = {}
	for i = 1, visible do
		local row = createRow(f, f.rowW)
		row:SetPoint("TOPLEFT", 0, -(i - 1) * R.ROW_H)
		f.rows[i] = row
		f.dividers[i] = createDivider(f, f.rowW)   -- the IGNORED heading, when it lands in this slot
		f.dividers[i]:SetPoint("TOPLEFT", 0, -(i - 1) * R.ROW_H)
		f.dividers[i]:Hide()
	end
	f.bar = Wg.ScrollBar(f, function(at) R.Scroll(f, at) end)
	f.bar:SetPoint("TOPRIGHT", 0, 0)
	f.bar:SetHeight(visible * R.ROW_H - 2)   -- the rows' own height: the last row has no gap under it
	f.guide = R.Guide(f, w)
	f.none = Wg.Text(f, "body", nil, 13)   -- a filter that leaves nobody: one line, not the first-run guide
	f.none:SetPoint("TOPLEFT", 12, -16)
	St.Color(f.none, St.SECOND)
	f.none:Hide()
	f:EnableMouseWheel(true)
	f:SetScript("OnMouseWheel", function(self, delta) R.Scroll(self, self.offset - delta) end)
	return f
end

-- Scroll so the row at `at` (0 = the first) is on top; clamped to the list.
function R.Scroll(f, at)
	f.offset = math.max(0, math.min(#(f.list or {}) - f.visible, at))
	R.Update(f, f.list, f.now, f.first)
end

local function fillRow(row, r, n, now, calibrated, alt)
	local c, p = r.c, r.p
	row.data = r
	local grey = r.group >= 5
	local ignored = r.ignored
	-- The whole row carries a faint state tint (baked into the row texture), alternating light and dark rows.
	local key = (not r.ignored and St.STATE[r.state]) and r.state or "max"   -- ignored: no state tint, no state rail
	St.Paint(row.base, ("row_%s_%d"):format(key, alt and 1 or 0))
	row.base:SetShown(not St.HostFrame())   -- under a host skin no tinted rows: the rail and the chip carry state   -- under a host skin only a faint wash: the rail and chip carry state
	St.Paint(row.stripe, "st_" .. key)
	row.stripe:SetAlpha(grey and 0.5 or 1)
	row.rank:SetText(n or "")
	Wg.SetPortrait(row.portrait, c, false, r.state)
	row.portrait.ring:SetShown(ns.selectedKey == r.key and not St.HostFrame())   -- ordinary rows: just the thin state line, less chrome
	row.portrait:SetAlpha(grey and 0.55 or 1)
	row.name:SetText(St.ClassText(c.class, c.full or "?", true))
	row.name:SetAlpha(grey and 0.75 or 1)
	-- Lv and last seen always show in full; the place is shortened with "..." to keep clear of the bar column.
	local ago = U.Ago(now - (c.t or now))
	local place = Wd.ShortPlace(c)
	local room = COL.bar - COL.text - 14
	-- "Lv 6 Warlock · Thunderbrew inn · 2d ago": the class in words too, so alts with one family name part at a glance
	local lv = ("Lv %d%s"):format(c.level or 0, c.class and (" " .. c.class:sub(1, 1) .. c.class:sub(2):lower()) or "")
	if place then
		row.sub:SetText(("%s  ·    ·  %s"):format(lv, ago))
		local fixed = row.sub:GetStringWidth()
		local fitted
		for _, form in ipairs(Wd.PlaceForms(place)) do
			row.sub:SetText(form)
			if row.sub:GetStringWidth() <= room - fixed then fitted = form break end
		end
		fitted = fitted or Wg.Fit(row.sub, place, math.max(30, room - fixed))
		row.sub:SetText(("%s  ·  %s  ·  %s"):format(lv, fitted, ago))
	else
		row.sub:SetText(("%s  ·  %s"):format(lv, ago))
	end
	-- An ignored character keeps its bar, in grey: how rested it is, without a state colour asking for attention.
	row.bar:SetShown(p ~= nil and (ignored or not grey))
	if p and (ignored or not grey) then Wg.SetBubbleBar(row.bar, p.pct, ignored and "max" or r.state, not calibrated and not ignored) end
	row.time:SetWidth(COL.value + Wg.VALUE_W - COL.bar)
	row.time:SetText(Wd.RowWhen(r, now))
	row.value:SetText(p and ((calibrated and "" or "~") .. math.floor(p.pct * 100) .. "%") or "")
	local vr, vg, vb = St.StateColor(ignored and "max" or r.state)
	row.value:SetTextColor(vr * 0.6 + 0.4, vg * 0.6 + 0.4, vb * 0.6 + 0.4)
	row.value:SetShown(p ~= nil and (ignored or not grey))
	if r.state == "max" or ignored then St.Color(row.time, St.MUTED) else St.Color(row.time, St.CREAM) end   -- the joke is not data
	row:SetAlpha(ignored and 0.5 or grey and 0.7 or 1)   -- max level rows recede; ignored ones further still
	row.time:SetAlpha(grey and 0.7 or 1)
	Wg.SetChip(row.chip, ignored and "max" or r.state, Wd.Chip(r))
	row.acct:SetText(St.AccountTag(c) or "")   -- beside the name: the 13 px meta line has no room left for it
	for _, o in ipairs(row.sel) do o:SetShown(ns.selectedKey == r.key) end
	row:Show()
end

function R.Update(f, list, now, first)
	f.list, f.now, f.first = list or {}, now, first or 1
	f.offset = math.max(0, math.min(f.offset, #f.list - f.visible))
	local calibrated = ns.DB().calib.n ~= nil
	for i = 1, f.visible do
		local r = f.list[i + f.offset]
		local div = f.dividers[i]
		if r and r.divider then
			f.rows[i]:Hide()
			div.label:SetText(("%s  ·  %d"):format(Wd.IGNORED, r.n))
			div.hint:SetText(r.collapsed and "Show" or "Hide")
			div.chev:SetTexCoord(0, 1, r.collapsed and 1 or 0, r.collapsed and 0 or 1)   -- down: there is more; up: fold
			div:Show()
		else
			div:Hide()
			-- numbered in play order; the ignored characters (after the heading) are not in it
			if r then fillRow(f.rows[i], r, not r.ignored and (i + f.offset + f.first - 1) or nil, now, calibrated, (i + f.offset) % 2 == 0)
			else f.rows[i]:Hide() end
		end
	end
	local filtered = ns.AccountFilter and ns.AccountFilter() ~= nil
	f.guide:SetShown(#f.list == 0 and not filtered)
	f.none:SetShown(#f.list == 0 and filtered)
	if #f.list == 0 and filtered then
		f.none:SetText(("No other characters on %s."):format((ns.AccountFilterLabel():gsub("^This", "this"))))
	end
	f.bar:SetRange(#f.list, f.visible, f.offset)
end
