-- XP buffs (1.5, ILL-1299 follow-up): any helpful aura that raises XP, found by a known spell id or by its
-- description; a toast and a chat line a few minutes before a timed one ends and once when it wears off (not on a
-- refresh, not in combat until it ends, never for an ignored character); a chip on NOW PLAYING.

local W = dofile("tests/world.lua")
local H = 3600

local BAG, FOOD, STAM, LOAD, PERM = 429959, 900001, 900002, 900003, 900004
local DESC = {
	[FOOD] = "Experience gained from killing monsters increased by 5% for 1 hour.",
	[STAM] = "Increases Stamina by 10 for 30 min.",
	[PERM] = "Discoverer's Delight. Increases experience gained by 10%.",
	[BAG] = "Resting in a cozy sleeping bag.",   -- found by its id alone
}

-- A world logged in with `auras` on the player: { id = {name, left (s), duration} }; duration 0 = permanent.
local function world(state)
	state = state or {}
	state.auras = state.auras or {}
	state.desc = state.desc or {}
	for k, v in pairs(DESC) do if state.desc[k] == nil then state.desc[k] = v end end
	state.setup = function(game, h)
		game.UISpecialFrames = {}
		game.GameTooltip = game.CreateFrame("GameTooltip", "GameTooltip")
		state.tip = {}
		game.GameTooltip.SetOwner = function() state.tip = {} end
		game.GameTooltip.AddLine = function(_, text) state.tip[#state.tip + 1] = text end
		game.SetPortraitTexture = function() end
		game.InCombatLockdown = function() return state.combat or false end
		game.UnitAffectingCombat = function() return state.combat or false end
		game.UnitIsDeadOrGhost = function() return state.dead or false end
		game.IsInInstance = function() return false end
		game.C_Spell = { GetSpellDescription = function(id) return state.desc[id] end, GetSpellName = function() return nil end }
		game.C_UnitAuras = {
			GetPlayerAuraBySpellID = function(id)   -- what Snapshot/Bag read for the bag's own buff
				local a = state.auras[id]
				return a and { spellId = id, name = a[1], duration = a[3] or 0, expirationTime = a[2] } or nil
			end,
			GetAuraDataByIndex = function(unit, i, filter)
				if unit ~= "player" or filter ~= "HELPFUL" then return nil end
				local ids = {}
				for id in pairs(state.auras) do
					if not (state.scanHides and state.scanHides[id]) then ids[#ids + 1] = id end
				end
				if state.scanSecret and i == #ids + 1 then return { name = "?", duration = 0, expirationTime = 0 } end
				if state.scanErrorAt and i == state.scanErrorAt then error("secret aura") end
				if state.scanErrorAt and i > state.scanErrorAt then i = i - 1 end
				table.sort(ids)
				local id = ids[i]
				if not id then return nil end
				local a = state.auras[id]
				return { spellId = id, name = a[1], icon = "Interface\\Icons\\X" .. id, duration = a[3] or 0,
					expirationTime = (a[3] or 0) > 0 and a[2] or 0 }
			end,
		}
		if state.bag then   -- a Cozy Sleeping Bag in bag 0, slot 1, on `bagCD` seconds of cooldown
			game.C_Container = {
				GetContainerNumSlots = function(bag) return bag == 0 and 1 or 0 end,
				GetContainerItemID = function(bag, slot) return (bag == 0 and slot == 1) and 211527 or nil end,
				GetItemCooldown = function() if state.bagCD then return h.Env().__now, state.bagCD + 0 end return 0, 0 end,
			}
			game.C_Item = { GetItemNameByID = function() return "Cozy Sleeping Bag" end }
		end
	end
	local _, h = W.New(state)
	state.toasts = {}
	local real = state.ns.Alerts.Toast
	state.ns.Alerts.Toast = function(t) state.toasts[#state.toasts + 1] = t return real(t) end
	return h, state
end

-- Put an aura on (left seconds from now, of `duration`), or take it off (nil).
local function aura(h, state, id, name, left, duration)
	state.auras[id] = left and { name, h.Env().__now + left, duration or left } or nil
	h.Fire("UNIT_AURA", "player")
end
local function advance(h, s) h.Env().__now = h.Env().__now + s end
local function tick(state) W.Tick(state) end
local function kinds(state, kind)
	local out = {}
	for _, t in ipairs(state.toasts) do if t.kind == kind then out[#out + 1] = t end end
	return out
end
local function said(h, needle)
	for _, l in ipairs(h.Printed()) do if l:find(needle, 1, true) then return true end end
	return false
end

local cases = {}

function cases.detects_a_known_id_and_a_description_match_and_records_them()
	local h, state = world()
	local X = state.ns.XPBuffs
	aura(h, state, BAG, "Well-Rested", 2 * H, 2 * H)
	aura(h, state, FOOD, "Hearty Feast", H, H)
	aura(h, state, STAM, "Well Fed", 30 * 60, 30 * 60)
	local ids = {}
	for _, b in ipairs(X.Current()) do ids[#ids + 1] = b.id end
	table.sort(ids)
	T.eq(table.concat(ids, ","), BAG .. "," .. FOOD, "the bag by id and the feast by its description, not the stamina food")
	local d = W.DB(h)
	T.eq(d.xpVerdicts[FOOD], true, "the feast's verdict cached")
	T.eq(d.xpVerdicts[STAM], false, "the stamina food's verdict cached as no")
	T.eq(d.xpBuffsSeen[FOOD].name, "Hearty Feast", "recorded for the desk: name")
	T.has(d.xpBuffsSeen[FOOD].desc, "increased by 5%", "and description")
	T.eq(d.xpBuffsSeen[FOOD].duration, H, "and duration")
	T.ok(d.xpBuffsSeen[STAM] == nil, "a buff that isn't XP isn't recorded")
	for _, b in ipairs(X.Current()) do
		if b.id == FOOD then T.eq(b.pct, 5, "its 5% read from the description") end
		if b.id == BAG then T.eq(b.pct, 3, "the bag's +3% known") end
	end
	T.clean(h)
end

function cases.matching_is_on_the_word_experience_and_reads_the_percent()
	local _, state = world()
	local X = state.ns.XPBuffs
	T.eq(X.Matches("Increases EXPERIENCE gained by 10%."), true, "any case")
	T.eq(X.Matches("Increases Stamina by 10."), false, "no")
	T.eq(X.Matches(""), nil, "not loaded yet: unknown, not no")
	T.eq(X.Percent("Experience gained from kills increased by 5%."), 5, "after the word")
	T.eq(X.Percent("Grants 2.5% more experience."), 2.5, "before the word")
	T.eq(X.Percent("Increases experience gained."), nil, "none")
end

function cases.a_description_that_loads_later_is_picked_up()
	local h, state = world({ desc = { [LOAD] = "" } })
	local X = state.ns.XPBuffs
	local changed = 0
	state.ns.RegisterCallback({}, "XPBUFFS_CHANGED", function() changed = changed + 1 end)
	aura(h, state, LOAD, "Mystery Stew", H, H)
	T.eq(#X.Current(), 0, "not known yet")
	T.ok(W.DB(h).xpVerdicts[LOAD] == nil, "an empty description is never cached as no")
	T.ok(X.pending[LOAD], "waiting for it")
	state.desc[LOAD] = "Experience gained increased by 4%."
	h.Fire("SPELL_TEXT_UPDATE", LOAD)
	T.eq(#X.Current(), 1, "found once its text arrives")
	T.eq(X.Current()[1].pct, 4, "with its percent")
	T.eq(W.DB(h).xpVerdicts[LOAD], true, "now cached")
	T.ok(changed >= 1, "NOW PLAYING told")
	T.clean(h)
end

function cases.a_description_that_never_loads_is_retried_a_few_times_only()
	local h, state = world({ desc = { [LOAD] = "" } })
	local X = state.ns.XPBuffs
	aura(h, state, LOAD, "Mystery Stew", H, H)
	W.RunTimers(state)   -- would never end if every retry scheduled another
	T.eq(X.tries[LOAD], X.RETRIES, "gave up after the retries")
	T.ok(not X.Retrying(), "no more retries")
	T.clean(h)
end

function cases.a_permanent_xp_buff_is_shown_but_never_alerted()
	local h, state = world()
	local X = state.ns.XPBuffs
	aura(h, state, PERM, "Discoverer's Delight", 0, 0)
	state.auras[PERM] = { "Discoverer's Delight", 0, 0 }
	h.Fire("UNIT_AURA", "player")
	T.eq(#X.Current(), 1, "shown")
	T.ok(X.Current()[1].expires == nil, "no end")
	T.ok(next(X.active) == nil, "not tracked for alerts")
	advance(h, 10 * H)
	tick(state)
	aura(h, state, PERM, nil)
	W.RunTimers(state)
	T.eq(#state.toasts, 0, "no warning, no wore-off")
	T.clean(h)
end

function cases.the_low_warning_fires_once_per_application_at_the_threshold()
	local h, state = world()
	aura(h, state, FOOD, "Hearty Feast", H, H)
	advance(h, H - 5 * 60 - 10)   -- 5 min 10 s left
	tick(state)
	T.eq(#kinds(state, "xpbuff_low"), 0, "not yet")
	advance(h, 15)   -- 4:55 left
	tick(state)
	local low = kinds(state, "xpbuff_low")
	T.eq(#low, 1, "at the threshold")
	T.eq(low[1].text, "Hearty Feast ends in 5 min", "says which and when")
	T.has(low[1].sub, "+5% XP", "and the bonus")
	T.ok(said(h, "Hearty Feast ends in 5 min (+5% XP)."), "a chat line too")
	advance(h, 60)
	tick(state)
	h.Fire("UNIT_AURA", "player")
	T.eq(#kinds(state, "xpbuff_low"), 1, "once")
	aura(h, state, FOOD, "Hearty Feast", H, H)   -- eaten again: a new application
	advance(h, H - 4 * 60)
	tick(state)
	T.eq(#kinds(state, "xpbuff_low"), 2, "again for the new application")
	T.clean(h)
end

function cases.the_threshold_is_an_option()
	local h, state = world()
	W.DB(h).opts.xpWarnMin = 12
	aura(h, state, FOOD, "Hearty Feast", H, H)
	advance(h, H - 11 * 60)
	tick(state)
	local low = kinds(state, "xpbuff_low")
	T.eq(#low, 1, "warned at 12 min")
	T.eq(low[1].text, "Hearty Feast ends in 11 min", "with the time left")
	local O = state.ns.Options
	O.SetXPWarn(40)
	T.eq(W.DB(h).opts.xpWarnMin, 15, "at most 15")
	O.SetXPWarn(0)
	T.eq(W.DB(h).opts.xpWarnMin, 1, "at least 1")
	T.clean(h)
end

function cases.a_short_buff_logged_in_inside_the_window_is_not_ending_news()
	local h, state = world()
	aura(h, state, FOOD, "Snack", 3 * 60, 3 * 60)   -- a 3-minute buff is never "ending in 5 min"
	tick(state)
	T.eq(#kinds(state, "xpbuff_low"), 0, "no warning")
	T.clean(h)
end

function cases.wore_off_fires_once_and_not_on_a_refresh()
	local h, state = world()
	aura(h, state, FOOD, "Hearty Feast", H, H)
	-- refreshed: off and on again within two seconds (eaten again)
	aura(h, state, FOOD, nil)
	advance(h, 1)
	aura(h, state, FOOD, "Hearty Feast", H, H)
	W.RunTimers(state)
	T.eq(#kinds(state, "xpbuff_gone"), 0, "a refresh is not a wear-off")
	advance(h, H + 1)
	aura(h, state, FOOD, nil)
	W.RunTimers(state)
	local gone = kinds(state, "xpbuff_gone")
	T.eq(#gone, 1, "wore off once")
	T.eq(gone[1].text, "Hearty Feast wore off", "says which")
	T.has(gone[1].sub, "+5% XP is gone", "and what it cost")
	T.ok(said(h, "Hearty Feast wore off"), "chat line")
	h.Fire("UNIT_AURA", "player")
	W.RunTimers(state)
	T.eq(#kinds(state, "xpbuff_gone"), 1, "only once")
	T.clean(h)
end

function cases.no_wore_off_when_dead_or_through_a_loading_screen()
	local h, state = world()
	aura(h, state, FOOD, "Hearty Feast", H, H)
	state.dead = true
	aura(h, state, FOOD, nil)
	W.RunTimers(state)
	T.eq(#kinds(state, "xpbuff_gone"), 0, "died: no wore-off")
	state.dead = false
	aura(h, state, FOOD, "Hearty Feast", H, H)
	h.Fire("PLAYER_LEAVING_WORLD")
	state.auras[FOOD] = nil
	h.Fire("UNIT_AURA", "player")
	h.Fire("PLAYER_ENTERING_WORLD", false, false)
	W.RunTimers(state)
	T.eq(#kinds(state, "xpbuff_gone"), 0, "zoned with time still left: no wore-off")
	T.clean(h)
end

function cases.alerts_wait_for_the_end_of_combat()
	local h, state = world()
	aura(h, state, FOOD, "Hearty Feast", H, H)
	state.combat = true
	advance(h, H - 4 * 60)
	tick(state)
	T.eq(#kinds(state, "xpbuff_low"), 0, "held in combat")
	advance(h, 4 * 60 + 1)
	aura(h, state, FOOD, nil)
	W.RunTimers(state)
	T.eq(#kinds(state, "xpbuff_gone"), 0, "the wear-off held too")
	state.combat = false
	h.Fire("PLAYER_REGEN_ENABLED")
	T.eq(#kinds(state, "xpbuff_low"), 0, "the low warning is stale once the buff is gone: dropped")
	T.eq(#kinds(state, "xpbuff_gone"), 1, "the wear-off shows after combat")
	T.clean(h)
end

function cases.an_ignored_character_gets_no_xp_buff_alerts()
	local h, state = world()
	W.DB(h).hidden[state.ns.MyKey()] = true
	aura(h, state, FOOD, "Hearty Feast", H, H)
	advance(h, H - 60)
	tick(state)
	advance(h, 61)
	aura(h, state, FOOD, nil)
	W.RunTimers(state)
	T.eq(#state.toasts, 0, "silent")
	T.ok(not said(h, "Hearty Feast"), "no chat either")
	T.clean(h)
end

function cases.each_alert_has_a_switch_default_on()
	local h, state = world()
	local d = W.DB(h)
	local panel = h.Env().RestedLevelingOptions
	FakeWoW.RunScript(panel, "OnShow")
	local found = {}
	for _, cb in ipairs(panel.checks) do
		if cb.sw.key == "alert_xpbuff_low" or cb.sw.key == "alert_xpbuff_gone" then
			found[cb.sw.key] = cb
			T.ok(cb:GetChecked(), cb.sw.key .. " on by default")
		end
	end
	T.ok(found.alert_xpbuff_low and found.alert_xpbuff_gone, "both switches on the page")
	T.ok(panel.xpWarn, "and the minutes slider")
	found.alert_xpbuff_low:SetChecked(false)
	FakeWoW.RunScript(found.alert_xpbuff_low, "OnClick")
	T.ok(d.alertsOff.xpbuff_low, "switched off")
	aura(h, state, FOOD, "Hearty Feast", H, H)
	advance(h, H - 60)
	tick(state)
	T.eq(#kinds(state, "xpbuff_low"), 0, "off: no warning")
	d.alertsOff.xpbuff_gone = true
	advance(h, 61)
	aura(h, state, FOOD, nil)
	W.RunTimers(state)
	T.eq(#kinds(state, "xpbuff_gone"), 0, "off: no wore-off")
	T.ok(not said(h, "wore off"), "and no chat line")
	T.clean(h)
end

function cases.the_real_toast_shows_and_its_menu_disables_the_kind()
	local h, state = world()
	aura(h, state, FOOD, "Hearty Feast", H, H)
	advance(h, H - 60)
	tick(state)
	local A = state.ns.Alerts
	local f = A.toasts[1]
	T.ok(f and f:IsShown(), "a toast")
	T.eq(f.text:GetText(), "Hearty Feast ends in 1 min", "the news")
	FakeWoW.RunScript(f, "OnMouseUp", "RightButton")
	T.has(A.menu.items[2].text:GetText(), "XP-buff ending", "the menu names the kind")
	FakeWoW.RunScript(A.menu.items[2], "OnClick")
	T.ok(W.DB(h).alertsOff.xpbuff_low, "Disable turns that kind off")
	T.clean(h)
end

function cases.the_sleeping_bag_says_lie_down_again_or_when_it_is_ready()
	local h, state = world({ bag = true })
	aura(h, state, BAG, "Well-Rested", 2 * H, 2 * H)
	tick(state)   -- on the bag: its "ready" reminder re-arms
	advance(h, 2 * H + 1)
	aura(h, state, BAG, nil)
	tick(state)   -- a minute tick inside the two seconds before the wore-off toast
	T.eq(#kinds(state, "bag"), 0, "the 'Sleeping bag ready' toast waits for the wore-off")
	W.RunTimers(state)
	local gone = kinds(state, "xpbuff_gone")
	T.eq(#gone, 1, "wore off")
	T.eq(gone[1].text, "Sleeping bag buff wore off", "the bag's own words")
	T.eq(gone[1].sub, "Lie down again for +3% XP", "off cooldown: lie down again")
	T.ok(said(h, "Sleeping bag buff wore off · lie down again for +3% XP."), "chat line")
	tick(state)
	T.eq(#kinds(state, "bag"), 0, "no second 'Sleeping bag ready' toast")

	local h2, s2 = world({ bag = true, bagCD = 34 * 60 })
	aura(h2, s2, BAG, "Well-Rested", 2 * H, 2 * H)
	advance(h2, 2 * H + 1)
	aura(h2, s2, BAG, nil)
	W.RunTimers(s2)
	T.eq(kinds(s2, "xpbuff_gone")[1].sub, "Ready in 34m", "on cooldown: when it's ready")
	T.clean(h)
	T.clean(h2)
end

function cases.now_playing_shows_the_xp_buffs_with_a_tooltip()
	local h, state = world()
	local X = state.ns.XPBuffs
	T.eq(X.ChipText({}, 0), nil, "none: no chip")
	T.eq(X.ChipText({ { name = "Hearty Feast", pct = 5, expires = 100 + H + 12 * 60 }, { name = "Well-Rested", pct = 3, expires = 100 + 2 * H } }, 100),
		"+8% XP  ·  1h 12m", "summed, and the soonest end")
	T.eq(X.ChipText({ { name = "Mystery Stew", expires = 100 + 40 * 60 } }, 100), "Mystery Stew  ·  40m", "no percent: the name")
	T.eq(X.ChipText({ { name = "Discoverer's Delight", pct = 10 } }, 100), "+10% XP", "permanent: no time")
	h.Slash("RESTEDLEVELING", "")
	local cur = state.ns.Main.frame.current
	T.ok(not cur.xp:IsShown(), "hidden with no XP buff")
	aura(h, state, FOOD, "Hearty Feast", H + 12 * 60, 2 * H)
	aura(h, state, BAG, "Well-Rested", 2 * H, 2 * H)
	T.ok(cur.xp:IsShown(), "shown")
	T.eq(cur.xp.text:GetText(), "+8% XP  ·  1h 12m", "on NOW PLAYING")
	FakeWoW.RunScript(cur.xp, "OnEnter")
	T.eq(state.tip[1], "XP buffs", "a tooltip")
	T.has(state.tip[2], "Hearty Feast", "soonest first")
	T.has(state.tip[2], "+5% XP  ·  1h 12m left", "with its bonus and time left")
	T.has(state.tip[3], "Well-Rested", "then the bag")
	local _, _, _, x = cur.xp:GetPoint(1)
	T.ok(cur.kicker:GetStringWidth() + x + cur.xp:GetWidth() <= state.ns.Widgets.COL.bar - state.ns.Widgets.COL.text,
		"clear of the bar column")
	T.clean(h)
end

-- Andy in game (1.5.0, Searing Gorge): "Sleeping bag buff wore off" in chat while Well-Rested x3 still had 14 min.
-- The index scan stopped listing it (Forever hides some aura data) though the buff was still on him. A buff with
-- time left is only "gone" when a direct lookup says it's not on you, from a scan that read every aura.
function cases.a_buff_the_scan_misses_but_is_still_on_is_not_worn_off()
	local h, state = world({ bag = true })
	aura(h, state, BAG, "Well-Rested", 2 * H, 2 * H)
	advance(h, 2 * H - 14 * 60)            -- 14 minutes left, like Andy's
	state.scanHides = { [BAG] = true }     -- the scan can't see it; the direct lookup still can
	h.Fire("UNIT_AURA", "player")
	W.RunTimers(state)
	T.eq(#kinds(state, "xpbuff_gone"), 0, "still on: no wore-off")
	T.ok(not said(h, "wore off"), "no chat line")
	T.eq(state.ns.DB().xpGoneLog[1].verdict, "kept", "logged as kept for the desk")
	state.scanHides = nil                  -- it reappears; when its time is really up it wears off once
	h.Fire("UNIT_AURA", "player")
	advance(h, 14 * 60 + 1)
	aura(h, state, BAG, nil)
	W.RunTimers(state)
	T.eq(#kinds(state, "xpbuff_gone"), 1, "then wears off once at the real end")
	T.clean(h)
end

function cases.an_unreadable_scan_never_reports_a_buff_with_time_left_gone()
	local h, state = world()
	aura(h, state, FOOD, "Hearty Feast", H, H)
	advance(h, 20 * 60)
	-- gone from both the scan and the direct lookup, but the scan had an aura it couldn't read: can't be sure
	state.scanSecret = true
	aura(h, state, FOOD, nil)
	W.RunTimers(state)
	T.eq(#kinds(state, "xpbuff_gone"), 0, "an unreadable aura could be it: say nothing")
	T.clean(h)
end

function cases.a_buff_clicked_off_with_time_left_still_says_wore_off()
	local h, state = world()
	aura(h, state, FOOD, "Hearty Feast", H, H)
	advance(h, 20 * 60)
	aura(h, state, FOOD, nil)              -- right-clicked off: scan and direct lookup both say gone
	W.RunTimers(state)
	T.eq(#kinds(state, "xpbuff_gone"), 1, "really removed: wore off")
	T.clean(h)
end

function cases.a_queued_wore_off_is_dropped_if_the_buff_is_on_after_combat()
	local h, state = world()
	aura(h, state, FOOD, "Hearty Feast", 3, H)
	state.combat = true
	advance(h, 4)
	aura(h, state, FOOD, nil)              -- ran out in combat: queued
	W.RunTimers(state)
	aura(h, state, FOOD, "Hearty Feast", H, H)   -- ate again before combat ended (state.combat keeps it queued)
	state.combat = false
	h.Fire("PLAYER_REGEN_ENABLED")
	T.eq(#kinds(state, "xpbuff_gone"), 0, "back on by the time combat ended: nothing to say")
	T.clean(h)
end

function cases.an_aura_that_errors_does_not_end_the_scan()
	local h, state = world({ bag = true })
	aura(h, state, BAG, "Well-Rested", 2 * H, 2 * H)
	advance(h, 60)
	state.scanErrorAt = 1                  -- the first slot errors (a secret aura); Well-Rested is listed after it
	h.Fire("UNIT_AURA", "player")
	W.RunTimers(state)
	T.eq(#kinds(state, "xpbuff_gone"), 0, "an erroring slot is skipped, not the end of the list")
	T.eq(#state.ns.XPBuffs.Current(), 1, "Well-Rested still listed")
	T.clean(h)
end

return cases
