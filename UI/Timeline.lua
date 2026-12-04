-- Rested Leveling: the fill timeline, the main window's second view (the band's ROSTER | TIMELINE tabs).
-- x runs from now to when the last filling character is full (whole days, 2 to 12), with a tick at each local
-- midnight labelled with the day ("Sat 5"), alternate days banded and a gold "now" line; one lane per character
-- (portrait and name), sorted by when each fills. A bar in the state colour ends at the moment that character is full,
-- with a marker and the day there, so the shortest bar is full soonest. One already full is a green dot on "now"; one
-- that fills after the 12-day cap runs to the edge with an arrow and its date; one not resting gets a red stub and what
-- to do instead of a date. Hover a lane for the exact "Full in ... (clock)".

local _, ns = ...
local St, Wg, Wd = ns.Style, ns.Widgets, ns.Words
local Tl = {}
ns.Timeline = Tl

local H, D = 3600, 86400
Tl.MIN_DAYS, Tl.MAX_DAYS = 2, 12
Tl.LABEL_W = 216        -- portrait, name and how full it is now
Tl.AXIS_H = 24          -- the tick labels over the plot
Tl.MAX_LANE_H = 46
Tl.END_W = 92           -- right of the plot: room for a lane's end label ("Sun 06:22") or an arrow and its date
Tl.STUB_W = 18          -- a not-resting lane's red stub from "now"
Tl.LABEL_GAP = 8        -- the least space between two axis labels
Tl.FLIP_UP = 8          -- a flipped end label sits this far above the lane's centre line (over the marker's top)

-- Pure layout ---------------------------------------------------------------------------------------------------------

-- The span: from now to the latest full moment among the filling lanes, rounded up to whole days, 2 to 12 days.
-- Lanes already full or not resting (`still`) don't stretch it.
function Tl.Span(lanes)
	local latest = 0
	for _, ln in ipairs(lanes) do
		if ln.left > 0 and not ln.still then latest = math.max(latest, ln.left) end
	end
	return math.max(Tl.MIN_DAYS, math.min(Tl.MAX_DAYS, math.ceil(latest / D))) * D
end

-- The lanes: every row with a projection (not max level or ignored), soonest full first, then by name. Each lane:
-- { row, left (s to full), frac (0..1 of the span), beyond (fills after the span: only past the 12-day cap), still
-- (parked outside: not filling to speak of, so it sorts after every filling lane and is never "next", like
-- Words.RowFull) }. Returns the lanes and the span (seconds); `span` forces one (tests).
function Tl.Lanes(rows, span)
	local out = {}
	for _, r in ipairs(rows or {}) do
		if r.p and r.group < 5 then
			local left = r.p.left or 0
			out[#out + 1] = { row = r, left = left, still = r.state == "outside" and left > 0 }
		end
	end
	table.sort(out, function(a, b)
		if a.still ~= b.still then return b.still end
		if a.left ~= b.left then return a.left < b.left end
		return (a.row.c.full or "") < (b.row.c.full or "")
	end)
	span = span or Tl.Span(out)
	for _, ln in ipairs(out) do
		ln.frac = math.min(1, ln.left / span)
		ln.beyond = not ln.still and ln.left > span
	end
	return out, span
end

-- The start of `ts`'s local day.
local function dayStart(ts, dateFn)
	local t = dateFn("*t", ts)
	return ts - t.hour * H - t.min * 60 - t.sec
end

-- The axis for `span` seconds from `now` over `plotW` px: { ticks, bands }.
--   ticks: one per local midnight inside the span, { frac, ts, label ("Sat 5"), shown, x (label's left, px), w }.
--     Labels sit just right of their line (the day that starts there). They are thinned to a regular cadence (every
--     day, every 2nd, ...) so that none is closer to the next than its own width plus a gap, and none runs into the
--     "Now" label; `widthFn(text)` measures one.
--   bands: the days as { from, to, shade } fractions; every other day is shaded, the partial first day never.
function Tl.Axis(now, span, plotW, widthFn, dateFn)
	dateFn = dateFn or date
	local ticks, bands = {}, {}
	local stop = now + span
	local m = dayStart(dayStart(now, dateFn) + 26 * H, dateFn)   -- the next midnight (+26 h then back: DST-safe)
	local from, k = now, 0
	local month = dateFn("*t", now).month
	while m < stop do
		local mo = dateFn("*t", m).month
		ticks[#ticks + 1] = { frac = (m - now) / span, ts = m, label = Wd.DayLabel(m, dateFn), month = mo,
			monthLabel = Wd.DayLabel(m, dateFn, true), newMonth = mo ~= month }
		month = mo
		bands[#bands + 1] = { from = (from - now) / span, to = (m - now) / span, shade = k % 2 == 1 }
		from, k = m, k + 1
		m = dayStart(m + 26 * H, dateFn)
	end
	bands[#bands + 1] = { from = (from - now) / span, to = 1, shade = k % 2 == 1 }
	-- Thin the labels: the cadence is the fewest days whose width holds the widest label.
	local dayPx, widest = plotW * D / span, 0
	for _, tk in ipairs(ticks) do
		tk.w = widthFn(tk.label)
		tk.x = tk.frac * plotW + 3
		widest = math.max(widest, tk.w, widthFn(tk.monthLabel))   -- either form fits the cadence
	end
	local step = 1
	while step * dayPx < widest + Tl.LABEL_GAP do step = step + 1 end
	local lastEnd, lastI = widthFn("Now") - 2, -math.huge   -- "Now" sits 2 px left of the now line
	-- A new month: the first label shown in it names the month ("Dec 1", or "Dec 2" when the 1st is thinned out).
	local named, monthOf = {}, nil
	for i, tk in ipairs(ticks) do
		local fits = function(w) return tk.x >= lastEnd + Tl.LABEL_GAP and tk.x + w <= plotW + Tl.END_W - 6 end
		tk.shown = i - lastI >= step and fits(tk.w)
		if tk.newMonth then monthOf = tk.month end
		if tk.shown and monthOf == tk.month and not named[tk.month] then
			local w = widthFn(tk.monthLabel)
			if fits(w) then tk.label, tk.w, tk.isMonth = tk.monthLabel, w, true end
			named[tk.month] = true
		end
		if tk.shown then lastEnd, lastI = tk.x + tk.w, i end
	end
	return { ticks = ticks, bands = bands, step = step }
end

-- What a lane says at its end: "Full" for one already full, "Sun 06:22" within 48 hours, else the day ("Sun 6");
-- the not-resting advice for one parked outside.
function Tl.Label(lane, now, dateFn)
	if lane.left <= 0 then return "Full" end
	if lane.still then return Wd.LANE_NOT_RESTING end
	return Wd.ShortWhen(now + lane.left, now, dateFn)
end

-- Every lane's end label (lane.label), with the time left after it ("Sun 6 · 2d 1h") where it tells lanes apart: on
-- the first two filling lanes, and on any filling lane whose day it shares with the lane before or after it.
Tl.WITH_LEFT = 2
function Tl.Labels(lanes, now, dateFn)
	local filling = {}
	for _, ln in ipairs(lanes) do
		ln.label = Tl.Label(ln, now, dateFn)
		if ln.left > 0 and not ln.still then
			filling[#filling + 1] = ln
			ln.day = Wd.DayKey(now + ln.left, dateFn)
		end
	end
	for i, ln in ipairs(filling) do
		local prev, nxt = filling[i - 1], filling[i + 1]
		if i <= Tl.WITH_LEFT or (prev and prev.day == ln.day) or (nxt and nxt.day == ln.day) then
			ln.label = ln.label .. " · " .. ns.Util.Duration(ln.left)
		end
	end
	return lanes
end

-- Widgets -------------------------------------------------------------------------------------------------------------

local function pool(list, i, make)
	list[i] = list[i] or make()
	list[i]:Show()
	return list[i]
end
local function hideFrom(list, n) for i = n, #list do list[i]:Hide() end end

Tl.HINT = "Hover a lane for its exact time to full. Click it for the card."
Tl.PCT_HEAD = "RESTED"
Tl.DETAIL_H = 26   -- the fixed detail line under the chart
-- The detail line for a lane: "Le Bankken  ·  Full in 19h 11m (today 23:12)  ·  1.4 levels banked  ·  Goldshire inn".
function Tl.Detail(r, now)
	return ("%s  ·  %s  ·  %s banked  ·  %s"):format(St.ClassText(r.c.class, r.c.full or "?"), Wd.RowFull(r, now),
		Wd.Levels(r.p.levels), Wd.Place(r.c))
end

local function lane(f)
	local l = CreateFrame("Frame", nil, f)
	l:EnableMouse(true)
	l.rule = l:CreateTexture(nil, "BACKGROUND", nil, 1)   -- a hairline between lanes
	St.Paint(l.rule, "sw_line")
	l.rule:SetPoint("BOTTOMLEFT", 0, 0)
	l.rule:SetPoint("BOTTOMRIGHT", 0, 0)
	l.rule:SetHeight(1)
	l.rule:SetAlpha(0.5)
	l.hover = l:CreateTexture(nil, "BACKGROUND", nil, 2)   -- the hovered lane, lit
	l.hover:SetAllPoints()
	l.hover:SetColorTexture(1, 0.85, 0.45, 0.05)
	l.hover:Hide()
	l.wash = l:CreateTexture(nil, "BACKGROUND", nil, 2)   -- a not-resting lane, faintly red across the plot
	l.wash:SetColorTexture(0.82, 0.23, 0.16, 0.08)
	l.portrait = Wg.Portrait(l, 28)
	l.portrait:SetPoint("LEFT", 8, 0)
	l.name = Wg.Text(l, "name", nil, 13)
	l.name:SetPoint("LEFT", l.portrait, "RIGHT", 14, 0)
	l.name:SetWidth(Tl.LABEL_W - 92)
	l.pct = Wg.Text(l, "small", nil, 12)   -- how full now
	l.pct:SetPoint("RIGHT", l, "LEFT", Tl.LABEL_W - 18, 0)
	l.pct:SetJustifyH("RIGHT")
	St.Color(l.pct, St.SECOND)
	l.bar = l:CreateTexture(nil, "ARTWORK")
	l.bar:SetHeight(10)
	l.cap = l:CreateTexture(nil, "ARTWORK", nil, 1)   -- past the 12-day cap: an arrow cap, the bar carries on
	St.Paint(l.cap, "tail_r")
	l.cap:SetSize(9, 14)
	l.marker = l:CreateTexture(nil, "OVERLAY")
	l.marker:SetSize(16, 16)
	l.when = Wg.Text(l, "small", nil, 13)
	-- Hover: the details go in the fixed line under the chart, never in a tooltip over another lane (desk steer r7).
	l:SetScript("OnEnter", function(self)
		local r = self.lane and self.lane.row
		if not r then return end
		f.detail:SetText(Tl.Detail(r, self.now or time()))
		l.hover:Show()
	end)
	l:SetScript("OnLeave", function() f.detail:SetText(Tl.HINT) l.hover:Hide() end)
	l:SetScript("OnMouseUp", function(self) if self.lane and ns.ShowDetail then ns.ShowDetail(self.lane.row.key) end end)
	return l
end

function Tl.Create(parent, w)
	local f = CreateFrame("Frame", nil, parent)
	f:SetWidth(w)
	-- More lanes than fit: the roster's scrollbar down the right, beside the lanes; the wheel scrolls them too.
	f.offset = 0
	f:EnableMouseWheel(true)
	f:SetScript("OnMouseWheel", function(self, delta) Tl.Scroll(self, self.offset - delta) end)
	f.bar = Wg.ScrollBar(f, function(at) Tl.Scroll(f, at) end)
	-- The lanes and their end labels leave the scrollbar its strip, as the roster rows do.
	f.laneW = w - Wg.SCROLL_W - Wg.SCROLL_GAP
	f.plotX, f.plotW = Tl.LABEL_W, f.laneW - Tl.LABEL_W - Tl.END_W
	f.bands, f.ticks, f.lanes = {}, {}, {}
	f.axisBuilds = 0   -- how often the axis was laid out (cached per minute and span; scrolling only moves lanes)
	f.nowLine = f:CreateTexture(nil, "OVERLAY", nil, 2)
	f.nowLine:SetWidth(2)
	f.nowLine:SetColorTexture(1, 0.84, 0.45, 0.9)
	f.nowLabel = Wg.Text(f, "label", nil, 12)
	f.nowLabel:SetText("Now")
	f.nowLabel:SetTextColor(1, 0.84, 0.45)
	f.measure = Wg.Text(f, "label", nil, 12)   -- sizes the axis labels (same font), never shown
	f.measure:Hide()
	f.order = Wg.Text(f, "label", nil, 12)   -- the lanes' order, named, so it never looks like the roster's
	f.order:SetText("BY TIME TO FULL")
	St.Color(f.order, St.MUTED)
	f.pctHead = Wg.Text(f, "label", nil, 12)   -- over the lanes' "79%" column: how rested each is now
	f.pctHead:SetText(Tl.PCT_HEAD)
	f.pctHead:SetJustifyH("RIGHT")
	St.Color(f.pctHead, St.MUTED)
	f.detail = Wg.Text(f, "body", nil, 13)   -- the hovered lane's details: a fixed line under the chart
	f.detail:SetPoint("BOTTOMLEFT", 8, 6)
	f.detail:SetPoint("BOTTOMRIGHT", -8, 6)
	St.Color(f.detail, St.SECOND)
	f.empty = Wg.Text(f, "body", nil, 13)
	f.empty:SetPoint("CENTER")
	St.Color(f.empty, St.SECOND)
	f.empty:SetText("Nobody to show yet: log your alts in and out once.")
	return f
end

local function x(f, frac) return f.plotX + frac * f.plotW end

-- Scroll so lane `at` (0 = the first) is on top; clamped in Update. Only the lanes move: the axis is cached.
function Tl.Scroll(f, at)
	f.offset = at
	if f.rows then Tl.Update(f, f.rows, f.now, f:GetHeight()) end
end

-- The day bands, midnight ticks with their labels, and the now line, behind `plotH` px of lanes.
local function drawAxis(f, now, span, plotTop, plotH, on)
	f.axisBuilds = f.axisBuilds + 1
	local axis = Tl.Axis(now, span, f.plotW, function(s) f.measure:SetText(s) return f.measure:GetStringWidth() end)
	f.axis = axis
	local nb = 0
	for _, b in ipairs(on and axis.bands or {}) do
		if b.shade then
			nb = nb + 1
			local t = pool(f.bands, nb, function()
				local tex = f:CreateTexture(nil, "BACKGROUND")
				tex:SetColorTexture(1, 0.9, 0.7, 0.045)   -- a faint warm band: alternate days, under the state colours
				return tex
			end)
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", f, "TOPLEFT", x(f, b.from), plotTop + 4)
			t:SetSize(math.max(1, (b.to - b.from) * f.plotW), plotH + 4)
		end
	end
	hideFrom(f.bands, nb + 1)
	local ticks = on and axis.ticks or {}
	for i, tk in ipairs(ticks) do
		local t = pool(f.ticks, i, function()
			local o = { line = f:CreateTexture(nil, "BACKGROUND", nil, 2), text = Wg.Text(f, "label", nil, 12) }
			o.line:SetColorTexture(1, 0.9, 0.7, 0.16)
			function o:Show() self.line:Show() self.text:Show() end
			function o:Hide() self.line:Hide() self.text:Hide() end
			return o
		end)
		t.line:ClearAllPoints()
		t.line:SetPoint("TOPLEFT", f, "TOPLEFT", x(f, tk.frac), plotTop + 4)
		t.line:SetSize(1, plotH + 4)
		t.text:ClearAllPoints()
		t.text:SetPoint("BOTTOMLEFT", f, "TOPLEFT", f.plotX + tk.x, plotTop + 6)
		t.text:SetText(tk.label)
		St.Color(t.text, St.CREAM)   -- axis labels at full reading contrast
		t.text:SetShown(tk.shown)
	end
	hideFrom(f.ticks, #ticks + 1)
	f.nowLine:ClearAllPoints()
	f.nowLine:SetPoint("TOPLEFT", f, "TOPLEFT", x(f, 0) - 1, plotTop + 4)
	f.nowLine:SetHeight(plotH + 4)
	f.nowLabel:ClearAllPoints()
	f.nowLabel:SetPoint("BOTTOMLEFT", f, "TOPLEFT", x(f, 0) - 2, plotTop + 6)
	f.order:ClearAllPoints()
	f.order:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 8, plotTop + 6)
	f.pctHead:ClearAllPoints()   -- right-aligned with the lanes' percentages
	f.pctHead:SetPoint("BOTTOMRIGHT", f, "TOPLEFT", Tl.LABEL_W - 18, plotTop + 6)
	for _, t in ipairs({ f.nowLine, f.nowLabel, f.order, f.pctHead }) do t:SetShown(on) end
end

-- One lane: its bar to the full moment, the marker and its end label.
local function drawLane(f, l, ln, now)
	local r = ln.row
	local cy = 0   -- lane centre
	Wg.SetPortrait(l.portrait, r.c, false, r.state)
	l.name:SetText(St.ClassText(r.c.class, r.c.full or "?"))
	l.pct:SetText(math.floor(r.p.pct * 100) .. "%")
	local state = St.STATE[r.state] and r.state or "max"
	local s = St.STATE[state]
	local endX = ln.frac * f.plotW
	if ln.left <= 0 then endX = 0 end   -- no empty track past the bar: the day bands are the scale, the bar is the news
	l.wash:ClearAllPoints()
	l.wash:SetPoint("TOPLEFT", l, "TOPLEFT", f.plotX, -2)
	l.wash:SetPoint("BOTTOMRIGHT", l, "BOTTOMLEFT", f.plotX + f.plotW, 2)
	l.wash:SetShown(ln.still)
	if ln.still then endX = Tl.STUB_W end   -- not resting: a short red stub, no bar to a date that misleads
	St.Paint(l.bar, "bar_" .. state)
	l.bar:ClearAllPoints()
	l.bar:SetPoint("LEFT", l, "LEFT", f.plotX, cy)
	l.bar:SetWidth(math.max(1, endX))
	l.bar:SetShown(ln.left > 0)
	l.cap:SetShown(ln.beyond)
	if ln.beyond then   -- solid to the edge, then an arrow: it carries on past the 12-day cap
		l.cap:SetVertexColor(s.r, s.g, s.b, 1)
		l.cap:ClearAllPoints()
		l.cap:SetPoint("LEFT", l.bar, "RIGHT", 0, 0)
	end
	St.Paint(l.marker, "pip_" .. state)   -- full: a green dot on "now"
	l.marker:ClearAllPoints()
	l.marker:SetPoint("CENTER", l, "LEFT", f.plotX + endX, cy)
	l.marker:SetShown(not ln.beyond)
	l.when:SetText(ln.label or Tl.Label(ln, now))
	if ln.still then l.when:SetTextColor(0.95, 0.45, 0.38) else l.when:SetTextColor(s.r * 0.5 + 0.45, s.g * 0.5 + 0.45, s.b * 0.5 + 0.4) end
	l.when:ClearAllPoints()
	local after = ln.beyond and (9 + 5) or 12   -- past the arrow cap, or past the marker
	-- Too long for the room left of the lane's right edge: flipped inside, right-aligned over the bar's end, raised
	-- clear of the bar and its marker.
	l.flipped = f.plotX + endX + after + l.when:GetStringWidth() > f.laneW - 4
	if l.flipped then
		l.when:SetPoint("BOTTOMRIGHT", l, "LEFT", f.plotX + endX + (ln.beyond and 9 or 0), cy + Tl.FLIP_UP)
	else
		l.when:SetPoint("LEFT", l, "LEFT", f.plotX + endX + after, cy)
	end
	l.endX = endX
end

-- Draw the timeline for `rows` at `now` in `h` px (the list's height).
function Tl.Update(f, rows, now, h)
	f:SetHeight(h)
	local lanes, span = Tl.Lanes(rows)
	Tl.Labels(lanes, now)
	local n = math.min(#lanes, ns.Main.VISIBLE)
	f.rows, f.now, f.span = rows, now, span
	f.offset = math.max(0, math.min(f.offset or 0, #lanes - n))
	f.empty:SetShown(n == 0)
	local laneH = n > 0 and math.min(Tl.MAX_LANE_H, math.floor((h - Tl.AXIS_H - Tl.DETAIL_H - 4) / n)) or 0
	f.detail:SetShown(n > 0)
	local plotTop, plotH = -Tl.AXIS_H, n * laneH
	-- The axis only when the minute, span, lane height or style changed: never on a scroll step.
	local key = ("%d:%d:%d:%s"):format(math.floor(now / 60), span, plotH, St.name or "")
	if f.axisKey ~= key then
		f.axisKey = key
		drawAxis(f, math.floor(now / 60) * 60, span, plotTop, plotH, n > 0)
	end
	for i = 1, n do
		local ln, l = lanes[i + f.offset], pool(f.lanes, i, function() return lane(f) end)
		l.lane, l.now = ln, now
		l:ClearAllPoints()
		l:SetPoint("TOPLEFT", f, "TOPLEFT", 0, plotTop - (i - 1) * laneH)
		l:SetSize(f.laneW, laneH)
		drawLane(f, l, ln, now)
		if l.hover:IsShown() then f.detail:SetText(Tl.Detail(ln.row, now)) end
	end
	hideFrom(f.lanes, n + 1)
	local hovered = false
	for i = 1, n do hovered = hovered or f.lanes[i].hover:IsShown() end
	if not hovered then f.detail:SetText(Tl.HINT) end
	f.bar:ClearAllPoints()
	f.bar:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, plotTop)
	f.bar:SetHeight(math.max(1, plotH))
	f.bar:SetRange(#lanes, n, f.offset)
	return n
end

-- The band's heading over the timeline, with the next one to fill: "WHEN EACH IS FULL  ·  Le Beouf full Sun 06:22".
Tl.TITLE = "WHEN EACH IS FULL"
function Tl.Header(rows, now, dateFn)
	now = now or time()
	for _, ln in ipairs((Tl.Lanes(rows))) do
		if ln.left > 0 and not ln.still then
			return ("%s  ·  %s full %s"):format(Tl.TITLE, ln.row.c.full or "?", Wd.ShortWhen(now + ln.left, now, dateFn))
		end
	end
	return Tl.TITLE
end

-- The band's two tabs: which view the main window shows (saved: d.opts.view, "timeline" or nil for the roster).
function Tl.View() return ns.DB().opts.view == "timeline" and "timeline" or "roster" end
function Tl.SetView(v)
	ns.DB().opts.view = v == "timeline" and "timeline" or nil
	if ns.Main and ns.Main.Refresh then ns.Main.Refresh() end
end
