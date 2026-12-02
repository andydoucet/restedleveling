-- 1.4 (ILL-1299 follow-up): Ignore. Andy: "a way to ignore bank alts, certain characters... click ignore and it grays it
-- out and puts it at the bottom of the list". Right-click a row (or the hero) for Ignore / Stop ignoring, the card's
-- button, /rlvl ignore|unignore (hide|show kept), the IGNORED · N heading that folds, and nothing ignored counts.

local W = dofile("tests/world.lua")
local H, D = 3600, 86400

local function alt(full, levels, ago, resting, extra)
	local c = { full = full, class = "MAGE", race = "Gnome", sex = 3, level = 20, xpMax = 10000,
		rested = math.floor(levels * 10000), resting = resting, restKind = resting and "inn" or "outside",
		zone = "Dun Morogh", subzone = "Kharanos", t = W.NOW - ago }
	for k, v in pairs(extra or {}) do c[k] = v end
	return c
end

-- Le Bankke (full: she would be #1), Le Nette (half), Le Dette (a little), Le Maxx (level 60).
local function world(state)
	state = state or {}
	state.saved = state.saved or { opts = {}, chars = {
		["N:Le Bankke@?"] = alt("Le Bankke", 1.5, 3 * D, true),
		["N:Le Nette@?"] = alt("Le Nette", 0.8, D, true),
		["N:Le Dette@?"] = alt("Le Dette", 0.3, D, false),
		["N:Le Maxx@?"] = alt("Le Maxx", 0, D, true, { level = 60, atMax = true }),
	} }
	local sounds = {}
	state.setup = function(game)
		game.UISpecialFrames = {}
		game.GameTooltip = game.CreateFrame("GameTooltip", "GameTooltip")
		game.SetPortraitTexture = function() end
		game.PlaySound = function(id) sounds[#sounds + 1] = id end
		game.SOUNDKIT = { RAID_WARNING = 8959 }
		game.GameMenuFrame = game.CreateFrame("Frame", "GameMenuFrame")
		game.GameMenuFrame:Hide()
	end
	local _, h = W.New(state)
	return h, state, sounds
end

local function plain(t) return (tostring(t or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function open(h) h.Slash("RESTEDLEVELING", "") return h.Env().RestedLevelingMain end
-- The roster as text: a name per row, "--IGNORED N" for the heading.
local function listed(main)
	local out = {}
	for _, r in ipairs(main.roster.list) do out[#out + 1] = r.divider and ("--" .. r.n) or r.c.full end
	return table.concat(out, ",")
end
local function rowFor(main, full)
	for _, row in ipairs(main.roster.rows) do
		if row:IsShown() and row.data and row.data.c.full == full then return row end
	end
end

local cases = {}

function cases.right_click_menu_ignores_and_stops_ignoring()
	local h, state = world()
	local main = open(h)
	T.eq(plain(main.hero.name:GetText()), "Le Bankke", "full: she is #1")
	FakeWoW.RunScript(main.hero, "OnClick", "RightButton")
	local menu = h.Env().RestedLevelingCharMenu
	T.ok(menu and menu:IsShown(), "right-click on the hero: our small menu")
	T.eq(menu.items[1].text:GetText(), "Ignore Le Bankke", "first: Ignore <Name>")
	T.eq(menu.items[2].text:GetText(), "Open details", "then Open details")
	FakeWoW.RunScript(menu.items[1], "OnClick")
	T.ok(not menu:IsShown(), "a choice closes it")
	T.ok(W.DB(h).hidden["N:Le Bankke@?"], "saved as ignored (d.hidden)")
	T.eq(plain(main.hero.name:GetText()), "Le Nette", "the next one takes #1")
	T.eq(listed(main), "Le Dette,Le Maxx,--1,Le Bankke", "ignored after max level, under its heading")
	local row = rowFor(main, "Le Bankke")
	T.ok(row, "her row is in the list")
	T.eq(row.chip.text:GetText(), "IGNORED", "chip says so")
	T.ok(math.abs(row:GetAlpha() - 0.5) < 0.01, "greyed out")
	T.eq(row.rank:GetText(), "", "not numbered in the play order")
	FakeWoW.RunScript(row, "OnClick", "RightButton")
	T.eq(menu.items[1].text:GetText(), "Stop ignoring Le Bankke", "the menu offers the way back")
	FakeWoW.RunScript(menu.items[1], "OnClick")
	T.ok(not W.DB(h).hidden["N:Le Bankke@?"], "no longer ignored")
	T.eq(plain(main.hero.name:GetText()), "Le Bankke", "back on top")
	T.eq(listed(main), "Le Nette,Le Dette,Le Maxx", "no heading with nobody ignored")
	FakeWoW.RunScript(rowFor(main, "Le Dette"), "OnClick", "RightButton")
	FakeWoW.RunScript(menu.items[2], "OnClick")
	T.ok(h.Env().RestedLevelingCard:IsShown(), "Open details opens the card")
	T.clean(h)
	T.ok(state.ns, "world")
end

function cases.row_tooltip_hints_the_right_click()
	local h = world()
	local main = open(h)
	local tip, lines = h.Env().GameTooltip, {}
	-- the tooltip's text, captured (the fake client does not model GameTooltip's lines)
	tip.SetOwner = function() end
	tip.AddLine = function(_, t) lines[#lines + 1] = tostring(t) end
	tip.AddDoubleLine = function(_, a, b) lines[#lines + 1] = tostring(a) .. " " .. tostring(b) end
	FakeWoW.RunScript(rowFor(main, "Le Dette"), "OnEnter")
	T.has(table.concat(lines, "\n"), "Right-click: ignore", "the hint")
	W.DB(h).hidden["N:Le Dette@?"] = true
	main:Hide()
	main:Show()
	lines = {}
	FakeWoW.RunScript(rowFor(main, "Le Dette"), "OnEnter")
	T.has(table.concat(lines, "\n"), "Right-click: stop ignoring", "the way back")
	T.clean(h)
end

function cases.card_button_toggles_ignore()
	local h = world()
	local main = open(h)
	FakeWoW.RunScript(rowFor(main, "Le Nette"), "OnClick")
	local card = h.Env().RestedLevelingCard
	local btn = card.stage.ignore
	T.ok(btn:IsShown(), "the card has an Ignore button")
	T.eq(btn.label:GetText(), "Ignore", "says Ignore")
	FakeWoW.RunScript(btn, "OnClick")
	T.ok(W.DB(h).hidden["N:Le Nette@?"], "ignored")
	T.eq(btn.label:GetText(), "Stop ignoring", "now offers the way back")
	T.eq(card.stage.chip.text:GetText(), "IGNORED", "the card's chip")
	T.eq(listed(main), "Le Dette,Le Maxx,--1,Le Nette", "the roster follows")
	FakeWoW.RunScript(btn, "OnClick")
	T.ok(not W.DB(h).hidden["N:Le Nette@?"], "stopped")
	T.eq(btn.label:GetText(), "Ignore", "and back")
	T.clean(h)
end

function cases.slash_ignore_unignore_and_the_old_aliases()
	local h = world()
	local main = open(h)
	h.Slash("RESTEDLEVELING", "ignore le dette")
	T.ok(W.DB(h).hidden["N:Le Dette@?"], "/rlvl ignore")
	h.Slash("RESTEDLEVELING", "unignore Le Dette")
	T.ok(not W.DB(h).hidden["N:Le Dette@?"], "/rlvl unignore")
	h.Slash("RESTEDLEVELING", "hide Le Dette")
	T.ok(W.DB(h).hidden["N:Le Dette@?"], "/rlvl hide still works")
	T.eq(listed(main), "Le Nette,Le Maxx,--1,Le Dette", "the window follows")
	h.Slash("RESTEDLEVELING", "show Le Dette")
	T.ok(not W.DB(h).hidden["N:Le Dette@?"], "/rlvl show still works")
	local help = false
	h.Slash("RESTEDLEVELING", "help")
	for _, l in ipairs(h.Printed()) do if l:find("/rlvl ignore|unignore", 1, true) then help = true end end
	T.ok(help, "listed in /rlvl help")
	T.clean(h)
end

function cases.the_heading_folds_and_the_fold_is_saved()
	local h, state = world()
	W.DB(h).hidden["N:Le Nette@?"], W.DB(h).hidden["N:Le Dette@?"] = true, true
	local main = open(h)
	T.eq(listed(main), "Le Maxx,--2,Le Dette,Le Nette", "two ignored under IGNORED · 2, open by default")
	local div
	for _, d in ipairs(main.roster.dividers) do if d:IsShown() then div = d end end
	T.ok(div, "the heading is a row of the list")
	T.eq(div.label:GetText(), "IGNORED  ·  2", "IGNORED · N")
	FakeWoW.RunScript(div, "OnClick")
	T.eq(W.DB(h).opts.ignoredCollapsed, true, "folded: saved")
	T.eq(listed(main), "Le Maxx,--2", "the heading stays, the rows go")
	T.eq(div.hint:GetText(), "Show", "and it says how to get them back")
	main:Hide()
	main:Show()
	T.eq(listed(main), "Le Maxx,--2", "still folded next time")
	FakeWoW.RunScript(div, "OnClick")
	T.eq(W.DB(h).opts.ignoredCollapsed, nil, "open again")
	T.eq(listed(main), "Le Maxx,--2,Le Dette,Le Nette", "rows back")
	T.ok(state.ns, "world")
	T.clean(h)
end

function cases.ignored_show_with_the_max_level_switch_off()
	local h = world()
	W.DB(h).hidden["N:Le Dette@?"] = true
	W.DB(h).opts.showGrey = false
	local main = open(h)
	T.eq(listed(main), "Le Nette,--1,Le Dette", "max level gone, ignored still listed")
	T.eq(main.greyLabel:GetText(), "Show max level characters", "the switch's new name")
	T.clean(h)
end

function cases.the_heading_takes_a_slot_in_the_five_row_scroll()
	local chars = {}
	for i = 1, 6 do chars[("N:Alt %d@?"):format(i)] = alt("Alt " .. i, 1.2 - i * 0.1, D, true) end
	chars["N:Bank@?"] = alt("Bank", 0.1, D, true)
	local h = world({ saved = { opts = {}, chars = chars, hidden = { ["N:Bank@?"] = true } } })
	local main = open(h)
	T.eq(#main.roster.list, 7, "five alts under the hero, the heading and the bank alt")
	T.ok(main.roster.bar:IsShown(), "more than five slots: it scrolls")
	main.roster:GetScript("OnMouseWheel")(main.roster, -2)
	T.ok(main.roster.dividers[4]:IsShown(), "scrolled: the heading in the fourth slot")
	T.eq(main.roster.rows[5].data.c.full, "Bank", "the bank alt under it, last")
	T.clean(h)
end

function cases.nothing_ignored_counts()
	local h, state = world()
	W.DB(h).hidden["N:Le Bankke@?"] = true
	local main = open(h)
	local ns = state.ns
	T.eq(plain(main.hero.name:GetText()), "Le Nette", "never the hero")
	T.lacks(main.legend.parts.full:GetText(), "1", "legend: no full one counted")
	T.eq(main.legend.parts.full:GetText(), "0 full", "0 full")
	local lanes = ns.Timeline.Lanes(ns.Rows())
	for _, ln in ipairs(lanes) do T.ok(ln.row.c.full ~= "Le Bankke", "no timeline lane") end
	T.lacks(ns.Broker.Text(ns.Rows({ hideGrey = true })), "1 full", "datatext")
	for _, r in ipairs(ns.Rows({ hideGrey = true, allAccounts = true })) do
		T.ok(r.c.full ~= "Le Bankke", "alerts' rows (next, fills, digest) leave her out")
	end
	-- a fill of the ignored character never toasts
	local newly = ns.Rules.NewlyFull(ns.Rows({ hideGrey = true, allAccounts = true }))
	T.eq(#newly, 0, "no filled-up toast")
	T.clean(h)
end

function cases.logged_into_an_ignored_character()
	local h, state, sounds = world({ resting = false, rested = 1000 })
	local main = open(h)
	local me = state.ns.MyKey()
	T.ok(me, "logged in")
	h.Slash("RESTEDLEVELING", "ignore Le Jette")
	T.ok(W.DB(h).hidden[me], "the bank alt you're on, ignored")
	h.Fire("PLAYER_CAMPING")
	T.ok(not (h.Env().RestedLevelingBanner and h.Env().RestedLevelingBanner:IsShown()), "no logout warning")
	T.eq(#sounds, 0, "no sound")
	local menu = h.Env().GameMenuFrame
	menu:Show()
	FakeWoW.RunScript(menu, "OnShow")
	T.ok(not (h.Env().RestedLevelingMenuStrip and h.Env().RestedLevelingMenuStrip:IsShown()), "no Esc card")
	local cur = main.current
	T.ok(not cur.pill:IsShown(), "no red NOT RESTING chip")
	T.ok(cur.ignored:IsShown(), "the strip says Ignored")
	T.eq(cur.ignored:GetText(), "Ignored", "in muted words")
	T.has(main.hero.steps[1].verb:GetText() or "", "log out here", "the plan never sends it to an inn")
	state.rested = 0
	h.Fire("PLAYER_XP_UPDATE")
	local function toasted()
		for _, t in ipairs(state.ns.Alerts.toasts) do if t:IsShown() then return true end end
		return false
	end
	T.ok(not toasted(), "no ran-out toast")
	h.Slash("RESTEDLEVELING", "unignore Le Jette")
	T.ok(cur.pill:IsShown() and not cur.ignored:IsShown(), "back to the chip")
	h.Fire("PLAYER_CAMPING")
	T.ok(h.Env().RestedLevelingBanner:IsShown(), "and the warning is back")
	h.Fire("LOGOUT_CANCEL")
	state.rested = 1000   -- the control: not ignored, running out does toast
	h.Fire("PLAYER_XP_UPDATE")
	state.rested = 0
	h.Fire("PLAYER_XP_UPDATE")
	T.ok(toasted(), "a ran-out toast once it counts again")
	T.clean(h)
end

function cases.settings_list_ignored_characters_with_stop_ignoring()
	local h = world()
	W.DB(h).hidden["N:Le Dette@?"] = true
	h.Slash("RESTEDLEVELING", "options")
	local page = h.Env().RestedLevelingSettings.page
	local s = page.ignSection
	T.eq(s.head:GetText(), "IGNORED CHARACTERS", "its own section")
	T.ok(not s.none:IsShown(), "no empty line")
	local row = page.ignRows[1]
	T.ok(row:IsShown(), "one row")
	T.eq(plain(row.name:GetText()), "Le Dette", "by name")
	T.eq(row.btn.label:GetText(), "Stop ignoring", "with Stop ignoring")
	FakeWoW.RunScript(row.btn, "OnClick")
	T.ok(not W.DB(h).hidden["N:Le Dette@?"], "stopped")
	T.ok(not row:IsShown() and s.none:IsShown(), "the list empties and says how to ignore")
	T.clean(h)
end

-- Hover must never hide a menu label: the HIGHLIGHT draw layer sits ABOVE OVERLAY text in the client, so an opaque
-- hover face there covered "Ignore <Name>" on mouseover (Andy, 1.4.0). Faces live under the text, shown on enter.
local function assertHoverKeepsText(menu, what)
	for i, b in ipairs(menu.items) do
		for _, r in ipairs({ b:GetRegions() }) do
			local layer = r.GetDrawLayer and r:GetDrawLayer()
			T.ok(layer ~= "HIGHLIGHT", what .. " item " .. i .. ": no face on the HIGHLIGHT layer (it draws over the label)")
		end
		T.ok(b.hl and not b.hl:IsShown(), what .. " item " .. i .. ": hover face hidden at rest")
		FakeWoW.RunScript(b, "OnEnter")
		T.ok(b.hl:IsShown(), what .. " item " .. i .. ": hover face on mouseover")
		T.ok(b.text:IsShown() and (b.text:GetText() or "") ~= "", what .. " item " .. i .. ": label still there on hover")
		FakeWoW.RunScript(b, "OnLeave")
		T.ok(not b.hl:IsShown(), what .. " item " .. i .. ": face gone when the pointer leaves")
	end
end

function cases.char_menu_hover_keeps_the_label()
	local h = world()
	local main = open(h)
	FakeWoW.RunScript(main.hero, "OnClick", "RightButton")
	assertHoverKeepsText(h.Env().RestedLevelingCharMenu, "character menu")
	T.clean(h)
end

return cases
