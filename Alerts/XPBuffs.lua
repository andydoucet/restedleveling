-- Rested Leveling: XP buffs (1.5, ILL-1299 follow-up). Any helpful aura on you that raises the XP you earn: the Cozy
-- Sleeping Bag's Well-Rested, a food buff, whatever else Forever adds. We can't know every one, so a short list of
-- known spell ids is the fast path and any other aura counts when its spell description mentions experience. The
-- verdict is cached per spell id; a description the client hasn't loaded yet is asked again (SPELL_TEXT_UPDATE, a
-- retry, the ticker) and never cached as "no".
-- Timed XP buffs get two dismissable toasts with a chat line, each its own alert kind with a switch: "<Buff> ends in
-- 5 min" once per application, and "<Buff> wore off" once (not when it is only refreshed, nor when you die or zone).
-- In combat they wait for PLAYER_REGEN_ENABLED. Permanent ones are only shown (NOW PLAYING's chip), never alerted.

local _, ns = ...
local U, Ru = ns.Util, ns.Rules
local X = {}
ns.XPBuffs = X

-- Known XP buffs by spell id: { pct, bag }. Well-Rested is the Cozy Sleeping Bag's (Snapshot's BAG_SPELL).
X.KNOWN = { [429959] = { pct = 3, bag = true } }
X.REFRESH = 2       -- gone and back within this many seconds: a refresh, not a wear-off
X.SLACK = 10        -- a buff that vanishes this close to its end time wore off on its own
X.MAX_AURAS = 40
X.BAG_PCT = 3

X.active = {}       -- spell id -> { id, name, icon, expires, duration, pct, bag, warned }: the timed XP buffs on you
X.list = {}         -- the last scan, every XP buff (timed or not), for NOW PLAYING
X.queue = {}        -- alerts held while in combat
X.pending = {}      -- spell ids on you whose description has not loaded yet (SPELL_TEXT_UPDATE rescans for them)
X.tries = {}        -- reads of each such description so far: the retry timer gives up after X.RETRIES
X.RETRIES = 5

-- Pure ----------------------------------------------------------------------------------------------------------------

-- Whether a spell description reads as an XP bonus: nil while it hasn't loaded (empty), else true or false.
function X.Matches(desc)
	if type(desc) ~= "string" or desc == "" then return nil end
	return desc:lower():find("experience", 1, true) ~= nil
end

-- The bonus in percent a description gives ("Experience gained increased by 3%."): the first "N%" after the word
-- experience, else the last one before it; nil when it names none.
function X.Percent(desc)
	if type(desc) ~= "string" then return nil end
	local low = desc:lower()
	local at = low:find("experience", 1, true)
	if not at then return nil end
	local after = low:sub(at):match("(%d+%.?%d*)%%")
	if after then return tonumber(after) end
	local before
	for n in low:sub(1, at):gmatch("(%d+%.?%d*)%%") do before = n end
	return tonumber(before)
end

-- "5 min" (rounded up: "ends in 5 min" at 4:58 left), at least 1.
function X.Minutes(left) return math.max(1, math.ceil((left or 0) / 60 - 0.001)) .. " min" end

local function num(v) return ("%g"):format(v) end

-- NOW PLAYING's line for the XP buffs on you, or nil with none: "+3% XP · 1h 12m" (the bonuses summed, when the
-- descriptions give them, and the soonest end among the timed ones), else the buff's name ("Well Fed · 40m").
function X.ChipText(list, now)
	if not list or #list == 0 then return nil end
	local sum, soon = 0, nil
	for _, b in ipairs(list) do
		if b.pct then sum = sum + b.pct end
		if b.expires then
			local left = b.expires - now
			if not soon or left < soon then soon = left end
		end
	end
	local what = sum > 0 and ("+" .. num(sum) .. "% XP") or (#list == 1 and list[1].name or (#list .. " XP buffs"))
	if soon then what = what .. "  ·  " .. U.Duration(math.max(60, soon)) end
	return what
end

-- The chip's tooltip: one { name, "+3% · 1h 12m" } per XP buff, soonest end first, permanent ones last.
function X.TipLines(list, now)
	local sorted = {}
	for i, b in ipairs(list or {}) do sorted[i] = b end
	table.sort(sorted, function(a, b)
		if (a.expires ~= nil) ~= (b.expires ~= nil) then return a.expires ~= nil end
		if a.expires and a.expires ~= b.expires then return a.expires < b.expires end
		return (a.name or "") < (b.name or "")
	end)
	local out = {}
	for _, b in ipairs(sorted) do
		local left = b.expires and (U.Duration(math.max(60, b.expires - now)) .. " left") or "permanent"
		out[#out + 1] = { b.name, b.pct and ("+" .. num(b.pct) .. "% XP  ·  " .. left) or left }
	end
	return out
end

-- Reading the game -----------------------------------------------------------------------------------------------------

local function description(id)
	return U.Str(U.Call(C_Spell and C_Spell.GetSpellDescription, id))
end

-- Whether spell `id` raises XP: true or false (cached in the saved data), or nil while its description is not loaded.
-- Also returns the description when it was read.
function X.Verdict(id, d)
	if X.KNOWN[id] then return true end
	local cached = d.xpVerdicts[id]
	if cached ~= nil then return cached end
	local desc = description(id)
	local yes = X.Matches(desc)
	if yes ~= nil then d.xpVerdicts[id] = yes end
	return yes, desc
end

-- The XP buffs on you: { id, name, icon, duration, expires (GetTime; nil when permanent), pct, bag }. Records each in
-- d.xpBuffsSeen and notes the auras whose description has not loaded (X.pending).
function X.Scan()
	local d = ns.DB()
	local out = {}
	local get = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
	if not get then return out end
	X.unreadable = 0
	for i = 1, X.MAX_AURAS do
		local ok, a = pcall(get, "player", i, "HELPFUL")
		-- An error or an unreadable slot is NOT the end of the list (stopping there dropped every buff after it and
		-- reported them worn off); only a clean nil is.
		if ok and a == nil then break end
		if not ok or type(a) ~= "table" then a = {} end
		local id = U.Num(a.spellId)
		if not id then X.unreadable = X.unreadable + 1 end   -- secret/hidden: it could be one of ours
		if id then
			local yes, desc = X.Verdict(id, d)
			if yes == nil then
				X.pending[id], X.tries[id] = true, (X.tries[id] or 0) + 1
			else
				X.pending[id], X.tries[id] = nil, nil
			end
			if yes then
				local seen = d.xpBuffsSeen[id]
				desc = desc or (seen and seen.desc) or description(id)
				local dur, exp = U.Num(a.duration) or 0, U.Num(a.expirationTime) or 0
				local known = X.KNOWN[id]
				local b = { id = id, name = U.Str(a.name) or (seen and seen.name) or ("Spell " .. id), icon = U.Safe(a.icon),
					duration = dur, expires = (dur > 0 and exp > 0) and exp or nil,
					pct = known and known.pct or X.Percent(desc), bag = known and known.bag or nil }
				out[#out + 1] = b
				seen = seen or {}
				seen.name, seen.desc, seen.duration = b.name, desc or seen.desc, dur
				d.xpBuffsSeen[id] = seen
			end
		end
	end
	return out
end

-- Whether spell `id` is still on the player, asked directly (not through the index scan). true / false, or nil when
-- the client can't say (no API, or the answer is unreadable).
function X.StillOn(id)
	local f = C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID
	if type(f) ~= "function" then return nil end
	local ok, a = pcall(f, id)
	if not ok then return nil end
	if a == nil then return false end
	return true   -- any answer at all, even with unreadable fields, means it's there
end

-- The last few wear-off decisions, kept in the saved data so the desk can read what the real client did.
local function note(b, verdict, why)
	local d = ns.DB()
	d.xpGoneLog = d.xpGoneLog or {}
	table.insert(d.xpGoneLog, 1, { id = b.id, name = b.name, left = math.floor((b.expires or 0) - GetTime()),
		verdict = verdict, why = why, unreadable = X.unreadable or 0, at = time() })
	while #d.xpGoneLog > 20 do table.remove(d.xpGoneLog) end
end

local function inCombat()
	return U.Call(InCombatLockdown) == true or U.Call(UnitAffectingCombat, "player") == true
end
local function dead() return U.Call(UnitIsDeadOrGhost, "player") == true end

-- The warning's lead time in seconds, from the saved minutes.
function X.WarnSeconds()
	return (tonumber(ns.DB().opts.xpWarnMin) or 5) * 60
end

-- Alerts -----------------------------------------------------------------------------------------------------------

local KIND = { low = "xpbuff_low", gone = "xpbuff_gone" }

-- The bag's line once its buff is gone: lie down again (off cooldown), or when it is ready.
local function bagAgain()
	if not ns.Bag then return nil end
	local state, cd = ns.Bag.State()
	if state == "cooldown" then return "ready in " .. U.Duration(math.max(60, cd or 0)), false end
	if state == "ready" or state == "active" then return "lie down again for +" .. X.BAG_PCT .. "% XP", true end
	return nil
end

-- The toast and chat line for one alert, or nil when it no longer applies (the buff was refreshed, came back, ran
-- out before a low warning could be shown).
function X.Message(kind, b, now)
	local pct = b.pct and ("+" .. num(b.pct) .. "% XP") or nil
	if kind == "low" then
		local left = (b.expires or 0) - now
		if left <= 0 or left > X.WarnSeconds() + 1 then return nil end
		local text = ("%s ends in %s"):format(b.name, X.Minutes(left))
		local sub = b.bag and ("Lie down on the bag to keep " .. (pct or "the bonus"))
			or ((pct and (pct .. "  ·  ") or "") .. "Refresh it to keep the bonus")
		return { kind = KIND.low, kicker = "XP BUFF ENDING", text = text, sub = sub, state = "near", icon = b.icon },
			text .. (pct and (" (" .. pct .. ")") or "") .. "."
	end
	if X.active[b.id] then return nil end   -- back on: a refresh
	if X.StillOn(b.id) then return nil end   -- still on you (a scan that couldn't read it): not gone
	if b.bag then
		local again, ready = bagAgain()
		if ready then ns.DB().bagReminded = true end   -- this says it: no second "Sleeping bag ready" toast
		local sub = again and (again:gsub("^%l", string.upper)) or ((pct or "The bonus") .. " is gone")
		return { kind = KIND.gone, kicker = "XP BUFF WORE OFF", text = "Sleeping bag buff wore off", sub = sub,
			state = ready and "resting" or "max", accent = "max", icon = b.icon or "Interface\\Icons\\INV_Misc_Bag_08" },
			"Sleeping bag buff wore off" .. (again and (" · " .. again) or "") .. "."
	end
	return { kind = KIND.gone, kicker = "XP BUFF WORE OFF", text = b.name .. " wore off",
		sub = (pct and (pct .. " is gone") or "Its XP bonus is gone") .. "  ·  eat or use it again", state = "max",
		accent = "max", icon = b.icon },
		b.name .. " wore off" .. (pct and (" · " .. pct .. " gone") or "") .. "."
end

-- Show an alert now (toast and chat), or hold it until combat ends. Ignored characters and switched-off kinds: none.
function X.Alert(kind, b)
	local d = ns.DB()
	if ns.MeIgnored() or not Ru.Enabled(d, KIND[kind]) then return end
	if inCombat() then X.queue[#X.queue + 1] = { kind, b } return end
	local toast, line = X.Message(kind, b, GetTime())
	if not toast then return end
	U.Print(line)
	ns.Alerts.Toast(toast)
end

function X.Flush()
	local q = X.queue
	X.queue = {}
	if #q > 0 then X.Update() end   -- what's on you now, before saying anything wore off
	for _, item in ipairs(q) do X.Alert(item[1], item[2]) end
end

-- Each timed buff warns once per application, when it has the warning's minutes left (and only if it lasted longer
-- than that to begin with: a 2-minute buff is not "ending").
function X.CheckLow(now)
	now = now or GetTime()
	local mark = X.WarnSeconds()
	for _, b in pairs(X.active) do
		local left = b.expires - now
		if not b.warned and left > 0 and left <= mark and b.duration > mark then
			b.warned = true
			X.Alert("low", b)
		end
	end
end

-- A timed buff went missing: wore off (or was clicked off). Not when dead, not when it went during a loading screen
-- unless its time was up, and not when it is back within X.REFRESH seconds (a refresh).
local function gone(b, zoned)
	if dead() then return end
	local natural = b.expires <= GetTime() + X.SLACK
	if zoned and not natural then return end
	if not natural then
		-- Time left on the clock, so it was clicked off, or the scan just couldn't see it (Forever hides some aura
		-- data, in combat especially). Only a direct lookup that says "not on you", from a scan that read every aura,
		-- counts as removed; anything else keeps tracking it.
		local still = X.StillOn(b.id)
		if still ~= false or (X.unreadable or 0) > 0 then
			note(b, "kept", still == nil and "no direct answer" or (still and "still on" or "unreadable scan"))
			if still ~= false then X.active[b.id] = b end   -- keep the timer we know
			return
		end
		note(b, "removed", "direct lookup: gone")
	else
		note(b, "expired", "timer ran out")
	end
	if b.bag then X.bagGoneAt = GetTime() end
	C_Timer.After(X.REFRESH, function()
		X.Update()
		if not X.zoning then X.Alert("gone", b) end   -- X.Message drops it if the buff is back (a refresh)
	end)
end

local function key(list)
	local parts = {}
	for i, b in ipairs(list) do parts[i] = b.id .. ":" .. math.floor(b.expires or 0) end
	return table.concat(parts, ",")
end

-- Rescan the auras and track the timed XP buffs. quiet: take what's there as the baseline (login), no alerts.
-- zoned: the first scan after a loading screen.
function X.Update(quiet, zoned)
	if not ns.Ready() or X.zoning then return end
	local list = X.Scan()
	local was = key(X.list)
	X.list = list
	local now, seen = GetTime(), {}
	for _, b in ipairs(list) do
		if b.expires then
			seen[b.id] = true
			local t = X.active[b.id]
			if not t then
				X.active[b.id] = b
				b.warned = quiet and b.expires - now <= X.WarnSeconds() or nil   -- login inside the window: said already
			else
				if b.expires > t.expires + 1 then t.warned = nil end   -- refreshed: a new application
				t.expires, t.duration, t.name, t.icon, t.pct = b.expires, b.duration, b.name, b.icon or t.icon, b.pct
			end
		end
	end
	local missing = {}
	for id, b in pairs(X.active) do
		if not seen[id] then missing[#missing + 1] = b end
	end
	for _, b in ipairs(missing) do   -- after the walk: gone() may put one back (still on, scan couldn't read it)
		X.active[b.id] = nil
		if not quiet then gone(b, zoned) end
	end
	if not quiet then X.CheckLow(now) end
	if X.Retrying() and not X.retry then   -- a description still loading: ask again shortly, a few times
		X.retry = true
		C_Timer.After(3, function() X.retry = nil; X.Update() end)
	end
	if key(list) ~= was then ns.Fire("XPBUFFS_CHANGED") end
end

-- The bag's buff just went: its wore-off alert speaks for the bag (Bag.lua's "ready" toast waits).
function X.BagHolding() return X.bagGoneAt ~= nil and GetTime() - X.bagGoneAt < X.REFRESH + 3 end

-- Whether an aura's description is still worth asking for again (some auras never have one).
function X.Retrying()
	for id in pairs(X.pending) do if (X.tries[id] or 0) < X.RETRIES then return true end end
	return false
end

-- What NOW PLAYING shows.
function X.Current() return X.list end

local frame = CreateFrame("Frame")
for _, e in ipairs({ "UNIT_AURA", "SPELL_TEXT_UPDATE", "PLAYER_REGEN_ENABLED", "PLAYER_LEAVING_WORLD",
	"PLAYER_ENTERING_WORLD" }) do pcall(frame.RegisterEvent, frame, e) end
frame:SetScript("OnEvent", function(_, event, a1)
	if event == "UNIT_AURA" then
		if a1 == "player" then X.Update() end
	elseif event == "SPELL_TEXT_UPDATE" then
		if a1 and X.pending[a1] then X.Update() end
	elseif event == "PLAYER_REGEN_ENABLED" then
		X.Flush()
	elseif event == "PLAYER_LEAVING_WORLD" then
		X.zoning = true
	elseif event == "PLAYER_ENTERING_WORLD" then
		local was = X.zoning
		X.zoning = nil
		if was then X.Update(false, true) end
	end
end)

ns.RegisterCallback(X, "LOGIN_DONE", function() X.zoning = nil X.Update(true) end)
C_Timer.NewTicker(5, function()   -- the low warning to the second-ish, without a timer per buff
	if not ns.Ready() then return end
	X.CheckLow()
end)
