-- The fill timeline (ILL-1272, reworked in 1.4.2 for ILL-1299): the axis runs from now to when the last filling
-- character is full (whole days, 2 to 12), with a tick at each local midnight labelled with its day, alternate days
-- banded; each lane's bar ends at its full moment; the main window's ROSTER | TIMELINE tabs (saved, migrated).

local W = dofile("tests/world.lua")
local H, D = 3600, 86400

-- A fixed clock: hours in UTC, so the pure tests read the same in any time zone.
local function utc(fmt, t) return os.date("!" .. fmt, t) end
local NOW = 1794600000 - (1794600000 % 86400) + 15 * H + 20 * 60   -- some day, 15:20

local RACES = { "Gnome", "Tauren", "NightElf", "Human", "Dwarf", "Orc" }
local function row(full, left, state, group, pct)
	return { key = full, c = { full = full, class = "MAGE", race = RACES[#full % #RACES + 1], sex = 3 },
		p = { left = left, levels = 1, pct = pct or 0.5 }, state = state, group = group or 3 }
end

local function alt(full, levels, resting)
	return { full = full, class = "MAGE", race = "Scourge", sex = 3, level = 20, xpMax = 10000,
		rested = math.floor(levels * 10000), resting = resting, restKind = resting and "inn" or "outside", t = W.NOW - H }
end

-- Andy's screenshot (1.4.1): two close to full, three about eight days out, one logged out in the wild.
local function andy()
	return {
		row("Le Pette", 8 * D + 2 * H, "resting", 3, 0.19),
		row("Le Hette", 30 * D, "outside", 4, 0.31),
		row("Le Jedde", 2 * D + 8 * H, "resting", 3, 0.76),
		row("Le Nette", 8 * D, "resting", 3, 0.20),
		row("Le Beouf", 2 * D + 1 * H, "resting", 3, 0.79),
		row("Le Jette", 7 * D + 20 * H, "resting", 3, 0.22),
	}
end

-- The main window open on the timeline, for drawing `rows` straight into it.
local function window(chars)
	local state = { saved = { opts = { view = "timeline" }, chars = chars or { ["N:Le Nette@?"] = alt("Le Nette", 1.2, true) } },
		setup = function(game)
			game.UISpecialFrames = {}
			game.GameTooltip = game.CreateFrame("GameTooltip", "GameTooltip")
			game.GameTooltip.SetOwner, game.GameTooltip.AddLine = function() end, function() end
			game.SetPortraitTexture = function() end
		end }
	local _, h = W.New(state)
	h.Slash("RESTEDLEVELING", "")
	return state.ns.Main.frame.timeline, state.ns, h
end

local function shown(tl)
	local out = {}
	for _, l in ipairs(tl.lanes) do if l:IsShown() then out[#out + 1] = l end end
	return out
end

local cases = {}

function cases.the_span_is_the_latest_fill_rounded_up_to_whole_days_from_2_to_12()
	local _, _, state = W.New({})
	local Tl = state.ns.Timeline
	local function span(rows) local _, s = Tl.Lanes(rows) return s / D end
	T.eq(span(andy()), 9, "Andy's: the last fills in 8d 2h, so 9 days")
	T.eq(span({ row("A", 3 * D, "resting") }), 3, "exactly 3 days is 3 days")
	T.eq(span({ row("A", 3 * D + 60, "resting") }), 4, "a minute over is the next whole day")
	T.eq(span({ row("A", 5 * H, "near") }), 2, "at least 2 days")
	T.eq(span({ row("A", 0, "full") }), 2, "everyone full: 2 days")
	T.eq(span({}), 2, "nobody: 2 days")
	T.eq(span({ row("A", 20 * D, "resting"), row("B", D, "resting") }), 12, "at most 12 days")
	T.eq(span({ row("A", D, "resting"), row("Parked", 40 * D, "outside") }), 2, "a not-resting lane never stretches it")
end

function cases.lanes_sort_by_fill_time_and_flag_the_ones_past_the_cap()
	local _, _, state = W.New({})
	local Tl = state.ns.Timeline
	local lanes, span = Tl.Lanes({ row("Later", 30 * H, "resting"), row("Beyond", 15 * D, "resting"),
		row("Done", 0, "full"), row("Max", 0, "max", 5), row("Soon", 4 * H, "near"), row("Parked", 9 * D, "outside") })
	local order = {}
	for i, l in ipairs(lanes) do order[i] = l.row.c.full end
	T.eq(table.concat(order, ","), "Done,Soon,Later,Beyond,Parked", "soonest first, not resting last; max level left out")
	T.eq(span, 12 * D, "capped at 12 days")
	T.eq(lanes[1].frac, 0, "full sits on now")
	T.ok(math.abs(lanes[3].frac - 30 * H / span) < 1e-9, "30h is 30h of the span")
	T.ok(lanes[4].beyond and lanes[4].frac == 1, "past the 12-day cap: to the edge, flagged")
	T.ok(lanes[5].still and not lanes[5].beyond, "not resting: still, never 'beyond'")
end

function cases.ticks_sit_on_local_midnights_labelled_with_the_day()
	local _, _, state = W.New({})
	local Tl = state.ns.Timeline
	local axis = Tl.Axis(NOW, 3 * D, 400, function(s) return #s * 6 end, utc)
	T.eq(#axis.ticks, 3, "three midnights in 3 days from 15:20")
	local first = NOW - (15 * H + 20 * 60) + D
	T.eq(axis.ticks[1].ts, first, "the first at the next midnight")
	T.ok(math.abs(axis.ticks[1].frac - (8 * H + 40 * 60) / (3 * D)) < 1e-9, "8h40m in")
	T.eq(axis.ticks[2].ts - axis.ticks[1].ts, D, "a day apart")
	T.eq(axis.ticks[1].label, utc("%a ", first) .. tonumber(utc("%d", first)), "weekday and date, 'Sat 5'")
	T.eq(#axis.bands, 4, "today's stub, two whole days and tomorrow's part")
	T.ok(not axis.bands[1].shade and axis.bands[2].shade and not axis.bands[3].shade and axis.bands[4].shade,
		"alternate days banded, today plain")
	T.eq(axis.bands[4].to, 1, "the last band runs to the edge")
end

-- The labels at the main window's real plot width, in the default font and the wider ElvUI one: never closer than
-- their own width plus a gap, never into "Now", and thinned to every 2nd day past a week.
function cases.tick_labels_never_overlap()
	local tl, ns, h = window()
	local Tl = ns.Timeline
	for _, scale in ipairs({ 1, 1.3 }) do
		local function width(s) return #s * 6 * scale end
		for _, days in ipairs({ 2, 7, 12 }) do
			for _, startHour in ipairs({ 0.5, 15.33, 23.9 }) do   -- just after midnight, mid-afternoon, just before
				local now = NOW - 15 * H - 20 * 60 + math.floor(startHour * H)
				local axis = Tl.Axis(now, days * D, tl.plotW, width, utc)
				local lastEnd, n = width("Now") - 2, 0
				for _, tk in ipairs(axis.ticks) do
					if tk.shown then
						n = n + 1
						T.ok(tk.x >= lastEnd + Tl.LABEL_GAP, ("%dd from %.1fh x%.1f: '%s' clear of the one before"):format(days, startHour, scale, tk.label))
						T.ok(tk.x + tk.w <= tl.plotW + Tl.END_W, "inside the lanes' width")
						lastEnd = tk.x + tk.w
					end
				end
				T.ok(n >= math.floor(days / axis.step) - 1, days .. "d: most days carry a label")
				if scale == 1 then
					T.eq(axis.step, days > 7 and 2 or 1, days .. "d: every day up to a week, every 2nd past it")
				end
			end
		end
	end
	T.clean(h)
end

function cases.lane_labels_say_when()
	local _, _, state = W.New({})
	local Tl = state.ns.Timeline
	T.eq(Tl.Label({ left = 0 }, NOW, utc), "Full", "already full")
	T.eq(Tl.Label({ left = 2 * H }, NOW, utc), utc("%a", NOW) .. " 17:20", "within 48h: day and time")
	T.eq(Tl.Label({ left = 40 * H }, NOW, utc), utc("%a", NOW + 40 * H) .. " 07:20", "still within 48h")
	T.eq(Tl.Label({ left = 3 * D }, NOW, utc), utc("%a ", NOW + 3 * D) .. tonumber(utc("%d", NOW + 3 * D)), "later: the day")
	T.eq(Tl.Label({ left = 9 * D, still = true }, NOW, utc), "Not resting · log in and hearth", "not resting: what to do")
end

-- Andy's screenshot: every bar was the same full-width orange. Now each ends at its own full moment.
function cases.bars_end_at_each_full_moment()
	local tl, ns, h = window()
	local Tl = ns.Timeline
	local now = W.NOW
	Tl.Update(tl, andy(), now, tl:GetHeight())
	local lanes = shown(tl)
	T.eq(#lanes, 5, "five lanes show (the sixth scrolls)")
	T.eq(tl.span, 9 * D, "9 days")
	local names = {}
	for i, l in ipairs(lanes) do names[i] = l.lane.row.c.full end
	T.eq(table.concat(names, ","), "Le Beouf,Le Jedde,Le Jette,Le Nette,Le Pette", "soonest full first")
	for _, l in ipairs(lanes) do
		T.ok(math.abs(l.endX / tl.plotW - l.lane.left / tl.span) < 1e-9, l.lane.row.c.full .. ": bar end = time to full / span")
		T.eq(l.bar:GetWidth(), l.endX, "the bar is that long")
		T.ok(not l.cap:IsShown() and l.marker:IsShown(), "a marker at the end, no arrow")
		T.has(l.when:GetText(), (os.date("%a", now + l.lane.left)), "the day it fills at the end")
	end
	T.ok(lanes[1].endX < 0.3 * tl.plotW and lanes[5].endX > 0.85 * tl.plotW, "the short bars read apart from the long")
	T.eq(lanes[1].when:GetText(), os.date("%a ", now + 2 * D + H) .. tonumber(os.date("%d", now + 2 * D + H)) .. " · 2d 1h",
		"Le Beouf, 2d 1h out: the day and the time left ('Sun 6 · 2d 1h')")
	T.ok(lanes[1].endX < lanes[2].endX and lanes[2].endX < lanes[3].endX, "different lengths")
	T.clean(h)
end

function cases.a_lane_past_the_cap_gets_the_arrow_and_its_date()
	local tl, ns, h = window()
	local now = W.NOW
	ns.Timeline.Update(tl, { row("Slow", 15 * D, "resting", 3, 0.02), row("Quick", 3 * D, "resting") }, now, tl:GetHeight())
	local lanes = shown(tl)
	local slow = lanes[2]
	T.eq(slow.lane.row.c.full, "Slow", "last")
	T.eq(tl.span, 12 * D, "the span stops at 12 days")
	T.ok(slow.cap:IsShown() and not slow.marker:IsShown(), "an arrow at the edge, no marker")
	T.eq(slow.endX, tl.plotW, "the bar runs to the edge")
	T.eq(slow.when:GetText(), os.date("%a ", now + 15 * D) .. tonumber(os.date("%d", now + 15 * D)) .. " · 15d",
		"its date in the lane, and the time left (one of the first two)")
	local p = slow.when.__points[#slow.when.__points]
	if slow.flipped then   -- too long for the room past the arrow: inside, ending at the arrow's tip
		T.eq(p[1], "BOTTOMRIGHT", "flipped: right-aligned")
		T.ok(p[4] <= tl.plotX + tl.plotW + 9 and p[4] - slow.when:GetStringWidth() >= tl.plotX, "flipped inside the plot")
	else
		T.ok(p[4] >= tl.plotX + tl.plotW + 9, "past the arrow")
		T.ok(p[4] + slow.when:GetStringWidth() <= tl.laneW, "inside the lane: no gutter column")
	end
	T.clean(h)
end

function cases.a_full_lane_is_a_green_dot_on_now()
	local tl, ns, h = window()
	ns.Timeline.Update(tl, { row("Done", 0, "full", 1, 1), row("Later", 3 * D, "resting") }, W.NOW, tl:GetHeight())
	local l = shown(tl)[1]
	T.eq(l.endX, 0, "on now")
	T.has(l.marker:GetTexture(), "pip_full", "a green dot")
	T.ok(not l.bar:IsShown(), "no bar")
	T.eq(l.when:GetText(), "Full", "says Full")
	T.clean(h)
end

function cases.a_not_resting_lane_is_red_last_and_says_what_to_do()
	local tl, ns, h = window()
	local Tl = ns.Timeline
	Tl.Update(tl, andy(), W.NOW, tl:GetHeight())
	FakeWoW.RunScript(tl, "OnMouseWheel", -5)
	local lanes = shown(tl)
	local l = lanes[#lanes]
	T.eq(l.lane.row.c.full, "Le Hette", "after every filling lane")
	T.eq(l.when:GetText(), "Not resting · log in and hearth", "what to do, not a date")
	T.eq(l.bar:GetWidth(), Tl.STUB_W, "a short stub, no bar to a date")
	T.has(l.bar:GetTexture(), "bar_outside", "in red")
	T.ok(l.wash:IsShown() and not l.cap:IsShown(), "a red lane, no arrow")
	for i = 1, #lanes - 1 do T.ok(not lanes[i].wash:IsShown(), "only that lane is red") end
	T.clean(h)
end

function cases.the_heading_says_when_each_is_full_and_names_the_soonest()
	local _, _, state = W.New({})
	local Tl = state.ns.Timeline
	local rows = andy()
	T.eq(Tl.Header(rows, NOW, utc), "WHEN EACH IS FULL  ·  Le Beouf full " .. utc("%a ", NOW + 2 * D + H)
		.. tonumber(utc("%d", NOW + 2 * D + H)), "soonest, by day")
	rows[#rows + 1] = row("Soon", 15 * H + 2 * 60, "near")
	T.eq(Tl.Header(rows, NOW, utc), "WHEN EACH IS FULL  ·  Soon full " .. utc("%a", NOW + 15 * H) .. " 06:22",
		"within 48h: day and time")
	T.eq(Tl.Header({ row("Done", 0, "full"), row("Parked", 9 * D, "outside") }, NOW, utc), "WHEN EACH IS FULL",
		"nobody filling: the title alone")
	T.lacks(Tl.Header(rows, NOW, utc), "48", "no 48 hours anywhere")
end

-- 1.4.2 review minor: a scroll step moves the lanes only; the axis (bands, ticks) is laid out once per minute and span.
function cases.scrolling_does_not_rebuild_the_axis()
	local chars = {}
	for i = 1, 12 do chars[("N:Alt %02d@?"):format(i)] = alt(("Alt %02d"):format(i), 0.05 * i, true) end
	local tl, ns, h = window(chars)
	local builds, made = tl.axisBuilds, 0
	T.ok(builds >= 1, "drawn once on open")
	local create = tl.CreateTexture
	tl.CreateTexture = function(...) made = made + 1 return create(...) end
	local top = tl.lanes[1].lane.row.c.full
	for _ = 1, 4 do FakeWoW.RunScript(tl, "OnMouseWheel", -1) end
	T.ok(tl.lanes[1].lane.row.c.full ~= top, "scrolled")
	T.eq(tl.axisBuilds, builds, "no axis rebuild on a scroll step")
	T.eq(made, 0, "no texture made on a scroll step")
	ns.Timeline.Update(tl, tl.rows, tl.now + 120, tl:GetHeight())
	T.eq(tl.axisBuilds, builds + 1, "a new minute lays it out again")
	T.eq(made, 0, "reusing its textures")
	T.clean(h)
end

function cases.main_window_switches_to_the_timeline_and_remembers_it()
	local saved = { opts = { view = "bogus" }, chars = {
		["N:Le Nette@?"] = alt("Le Nette", 1.2, true), ["N:Le Dette@?"] = alt("Le Dette", 0.3, false) } }
	local state = { saved = saved, setup = function(game)
		game.UISpecialFrames = {}
		game.GameTooltip = game.CreateFrame("GameTooltip", "GameTooltip")
		game.GameTooltip.SetOwner, game.GameTooltip.AddLine = function() end, function() end
		game.SetPortraitTexture = function() end
	end }
	local _, h = W.New(state)
	T.eq(W.DB(h).opts.view, nil, "a bad saved view is the roster")
	h.Slash("RESTEDLEVELING", "")
	local f = state.ns.Main.frame
	T.ok(f.roster:IsShown() and not f.timeline:IsShown(), "the roster first")
	local tab
	for _, b in ipairs(f.tabs) do if b.view == "timeline" then tab = b end end
	FakeWoW.RunScript(tab, "OnClick")
	T.eq(W.DB(h).opts.view, "timeline", "remembered")
	T.ok(f.timeline:IsShown() and not f.roster:IsShown(), "the timeline replaces the roster")
	T.has(f.header:GetText(), "WHEN EACH IS FULL  ·  Le Nette full ", "the band says what it shows, and who fills next")
	T.eq(#shown(f.timeline), 2, "one lane per character")
	T.eq(f.timeline.detail:GetText(), state.ns.Timeline.HINT, "a fixed detail line under the chart")
	FakeWoW.RunScript(f.timeline.lanes[1], "OnEnter")
	T.has(f.timeline.detail:GetText(), "banked", "hover fills the detail line, not a tooltip over another lane")
	FakeWoW.RunScript(f.timeline.lanes[1], "OnLeave")
	T.eq(f.timeline.detail:GetText(), state.ns.Timeline.HINT, "and leaving restores the hint")
	T.clean(h)
end

-- Review (ILL-1272): a character parked outside is not filling: it never heads the timeline as "full in 2d" and sorts
-- after every filling lane.
function cases.a_near_cap_outside_alt_is_not_next()
	local _, _, state = W.New({})
	local Tl = state.ns.Timeline
	local rows = { row("Parked", 2 * D, "outside"), row("Inn", 5 * D, "resting") }
	local lanes = Tl.Lanes(rows)
	T.eq(lanes[1].row.c.full, "Inn", "the filling one first")
	T.ok(lanes[2].still, "the parked one marked still")
	T.has(Tl.Header(rows), "Inn full ", "the heading names the one that fills")
	T.lacks(Tl.Header(rows), "Parked", "not the parked one")
end

-- Review (ILL-1272): more characters than lanes: the mouse wheel scrolls the timeline like the roster.
function cases.the_wheel_scrolls_lanes_past_the_fifth()
	local chars = {}
	for i = 1, 12 do chars[("N:Alt %02d@?"):format(i)] = alt(("Alt %02d"):format(i), 0.05 * i, true) end
	local tl, ns, h = window(chars)
	local function first() return tl.lanes[1].lane.row.c.full end
	local top = first()
	FakeWoW.RunScript(tl, "OnMouseWheel", -3)
	T.ok(first() ~= top, "scrolled: the first lane is another character")
	FakeWoW.RunScript(tl, "OnMouseWheel", -10)
	T.eq(tl.offset, 12 - ns.Main.VISIBLE, "no further than the last lane")
	FakeWoW.RunScript(tl, "OnMouseWheel", 20)
	T.eq(first(), top, "and back to the top")
	T.clean(h)
end

-- 1.5 polish: end labels tell lanes apart. The first two carry the time left ("Sun 6 · 2d 1h"), and so does any lane
-- that ends on the same day as the lane before or after it; a lane alone on its day keeps just the day.
function cases.end_labels_add_the_time_left_where_it_tells_lanes_apart()
	local _, _, state = W.New({})
	local Tl = state.ns.Timeline
	local lanes = Tl.Lanes({ row("A", D, "resting"), row("B", 3 * D, "resting"), row("C", 5 * D, "resting"),
		row("D", 7 * D, "resting"), row("E", 7 * D + H, "resting"), row("Done", 0, "full"), row("Parked", 9 * D, "outside") })
	Tl.Labels(lanes, NOW, utc)
	local by = {}
	for _, ln in ipairs(lanes) do by[ln.row.c.full] = ln.label end
	local function day(s) return utc("%a ", NOW + s) .. tonumber(utc("%d", NOW + s)) end
	T.eq(by.A, utc("%a", NOW + D) .. " 15:20 · 1d", "first filling lane (within 48 hours: the clock), with the time left")
	T.eq(by.B, day(3 * D) .. " · 3d", "second: with the time left")
	T.eq(by.C, day(5 * D), "alone on its day: the day only")
	T.eq(by.D, day(7 * D) .. " · 7d", "shares its day with the next: with the time left")
	T.eq(by.E, day(7 * D + H) .. " · 7d 1h", "and the next with it: the two read apart")
	T.eq(by.Done, "Full", "a full lane stays Full")
	T.eq(by.Parked, "Not resting · log in and hearth", "a parked lane keeps its advice")
end

-- Every lane's end label stays inside the lane, flipped inside the bar when the room past the marker is too short.
function cases.end_labels_never_run_off_the_right_edge()
	local tl, ns, h = window()
	local Tl = ns.Timeline
	for _, scale in ipairs({ 1, 1.3 }) do
		FakeWoW.fontScale = scale
		tl.axisKey = nil
		Tl.Update(tl, { row("Soon", 2 * D + H, "resting"), row("Same", 8 * D, "resting"), row("Same2", 8 * D + 2 * H, "resting"),
			row("Edge", 9 * D - H, "resting"), row("Last", 9 * D - 30 * 60, "resting") }, W.NOW, tl:GetHeight())
		local flipped = 0
		for _, l in ipairs(shown(tl)) do
			local p = l.when.__points[#l.when.__points]
			local w = l.when:GetStringWidth()
			if l.flipped then
				flipped = flipped + 1
				T.eq(p[1], "BOTTOMRIGHT", l.lane.row.c.full .. ": flipped, right-aligned")
				T.ok(p[4] <= tl.laneW - 4 and p[4] - w >= tl.plotX, l.lane.row.c.full .. ": inside the plot")
				T.ok(p[5] >= Tl.FLIP_UP, "raised clear of the bar")
			else
				T.ok(p[4] + w <= tl.laneW - 4, ("x%.1f %s: '%s' inside the lane"):format(scale, l.lane.row.c.full, l.when:GetText()))
			end
		end
		T.ok(flipped >= 1, "the long labels at the edge flip")
	end
	FakeWoW.fontScale = nil
	T.clean(h)
end

-- 1.5 polish: the first tick of a new month names the month ("Dec 1"); a lane end or heading in another month than
-- today's carries it too ("Tue 1 Dec").
local NOV28 = 1795879200   -- Sat 28 Nov 2026, 15:20 UTC
function cases.a_new_month_is_named_on_its_first_tick()
	local _, _, state = W.New({})
	local Tl = state.ns.Timeline
	local axis = Tl.Axis(NOV28, 6 * D, 600, function(s) return #s * 6 end, utc)
	local labels = {}
	for i, tk in ipairs(axis.ticks) do labels[i] = tk.shown and tk.label or "-" end
	T.eq(table.concat(labels, ","), "Sun 29,Mon 30,Dec 1,Wed 2,Thu 3,Fri 4", "the 1st reads Dec 1, the rest the weekday")
	-- thinned to every 2nd day from Sun 29: the 1st is not shown, so the 2nd names the month
	local thin = Tl.Axis(NOV28, 6 * D, 120, function(s) return #s * 6 end, utc)
	local shownLabels = {}
	for _, tk in ipairs(thin.ticks) do if tk.shown then shownLabels[#shownLabels + 1] = tk.label end end
	T.ok(thin.step >= 2, "thinned")
	local firstDec
	for _, l in ipairs(shownLabels) do if l:find("^Dec") then firstDec = firstDec or l end end
	T.ok(firstDec, "a shown label names December: " .. table.concat(shownLabels, ","))
	for _, l in ipairs(shownLabels) do if l ~= firstDec then T.lacks(l, "Dec", "only once") end end
	-- a span inside one month names none
	local plain = Tl.Axis(NOV28 - 10 * D, 6 * D, 600, function(s) return #s * 6 end, utc)
	for _, tk in ipairs(plain.ticks) do T.ok(not tk.label:find("Nov") and not tk.label:find("Dec"), "same month: weekdays only") end
end

function cases.labels_in_another_month_carry_it()
	local _, _, state = W.New({})
	local Tl, Wd = state.ns.Timeline, state.ns.Words
	T.eq(Wd.ShortWhen(NOV28 + 3 * D, NOV28, utc), "Tue 1 Dec", "next month: weekday, day and month")
	T.eq(Wd.ShortWhen(NOV28 + D + 6 * H, NOV28, utc), "Sun 21:20", "within 48 hours: the clock")
	T.eq(Wd.ShortWhen(NOV28 + 2 * D + 6 * H, NOV28, utc), "Mon 30", "this month: as before")
	T.eq(Tl.Label({ left = 3 * D }, NOV28, utc), "Tue 1 Dec", "a lane's end")
	T.eq(Tl.Header({ row("Next", 3 * D, "resting") }, NOV28, utc), "WHEN EACH IS FULL  ·  Next full Tue 1 Dec", "the heading")
end

-- 1.5 polish: the percent column is labelled, in the same small caps as BY TIME TO FULL, over the percentages.
function cases.the_percent_column_is_headed_rested()
	local tl, ns, h = window()
	ns.Timeline.Update(tl, andy(), W.NOW, tl:GetHeight())
	T.eq(tl.pctHead:GetText(), "RESTED", "the heading")
	T.ok(tl.pctHead:IsShown(), "shown with lanes")
	T.eq(tl.pctHead:GetFont(), tl.order:GetFont(), "the same font as BY TIME TO FULL")
	local p = tl.pctHead.__points[#tl.pctHead.__points]
	local lp = tl.lanes[1].pct.__points[#tl.lanes[1].pct.__points]
	T.eq(p[1], "BOTTOMRIGHT", "right-aligned")
	T.eq(p[4], lp[4], "over the lanes' percentages")
	T.ok(8 + tl.order:GetStringWidth() + 8 <= p[4] - tl.pctHead:GetStringWidth(), "clear of BY TIME TO FULL")
	ns.Timeline.Update(tl, {}, W.NOW, tl:GetHeight())
	T.ok(not tl.pctHead:IsShown(), "hidden with no lanes")
	T.clean(h)
end

return cases
