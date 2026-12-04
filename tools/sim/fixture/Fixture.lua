-- Offline-render fixture for wow-ui-sim: Andy's real roster as saved data, the logged-in character's identity and
-- a pinned clock so renders are the same every run. Loaded only into the render sandbox (tools/render.sh), never
-- installed in the game. Everything it sets is input data; all drawing is the real addon.

local T0 = 1795514400          -- pinned "now" (Tue 24 Nov 2026, 04:00 local in the sim)
local H, D = 3600, 86400
local startGT = GetTime()
local realTime = time
time = function(t) if t then return realTime(t) end return T0 + math.floor(GetTime() - startGT) end

-- The logged-in character: Jacques Hammer, level 24 Orc shaman, out in the Barrens, not resting.
RLFIX = { rested = 15200, xp = 9100, xpMax = 25200, level = 24, resting = false, first = "Jacques", surname = "Hammer" }
if RLFIX_CASE == "andy" then   -- Andy's first in-game run (ILL-1274): on Le Nette, level 1, nothing rested, outside
	RLFIX = { rested = 0, xp = 120, xpMax = 400, level = 1, resting = false, first = "Le", surname = "Nette" }
end
if RLFIX_CASE == "v112" or RLFIX_CASE == "many" or RLFIX_CASE == "few" then   -- Andy's 1.1.2 screenshot (ILL-1272), 1.3.1 many/few: on Le Jette, level 48 gnome warrior, outside
	RLFIX = { rested = 260, xp = 40100, xpMax = 93800, level = 48, resting = false, first = "Le", surname = "Jette",
		race = "Gnome", class = "WARRIOR", zone = "Feralas", subzone = "The Twin Colossals", bind = "Feathermoon Stronghold" }
end
if RLFIX_CASE == "t142" or RLFIX_CASE == "t142two" or RLFIX_CASE == "t142cap" or RLFIX_CASE == "x150" then
	-- 1.4.2 timeline: logged in on Le Zette, out in Westfall (the logged-in character has its own strip, not a lane)
	RLFIX = { rested = 3100, xp = 5200, xpMax = 12400, level = 14, resting = false, first = "Le", surname = "Zette",
		race = "Human", class = "WARRIOR", zone = "Westfall", subzone = "Jangolode Mine", bind = "Sentinel Hill" }
end
local function wrap(name, fn) local orig = _G[name]; _G[name] = function(...) return fn(orig, ...) end end
wrap("UnitNameUnmodified", function(o, u, ...) if u == "player" then return RLFIX.first, RLFIX.surname end return o(u, ...) end)
wrap("UnitName", function(o, u, ...) if u == "player" then return RLFIX.first, RLFIX.surname end return o(u, ...) end)
wrap("UnitLevel", function(o, u, ...) if u == "player" then return RLFIX.level end return o(u, ...) end)
wrap("UnitXP", function(o, u, ...) if u == "player" then return RLFIX.xp end return o(u, ...) end)
wrap("UnitXPMax", function(o, u, ...) if u == "player" then return RLFIX.xpMax end return o(u, ...) end)
wrap("UnitRace", function(o, u, ...) if u == "player" then return RLFIX.race or "Orc", RLFIX.race or "Orc", 2 end return o(u, ...) end)
if RLFIX.class then
	wrap("UnitClass", function(o, u, ...) if u == "player" then return "Warrior", RLFIX.class, 1 end return o(u, ...) end)
	wrap("UnitSex", function(o, u, ...)
		if u == "player" then return 3 end
		if type(u) ~= "string" then return nil end   -- the sim's UnitSex refuses what the game's tolerates (ElvUI)
		return o(u, ...)
	end)
end
wrap("UnitFactionGroup", function(o, u, ...) if u == "player" then return "Horde", "Horde" end return o(u, ...) end)
wrap("GetXPExhaustion", function() return RLFIX.rested end)
wrap("IsResting", function() return RLFIX.resting end)
wrap("GetRealmName", function() return "" end)            -- Forever hides the realm
wrap("GetRealZoneText", function() return RLFIX.zone or "The Barrens" end)
wrap("GetSubZoneText", function() return RLFIX.subzone or "Southern Barrens" end)
wrap("GetMaxPlayerLevel", function() return 60 end)
if GetMaxLevelForPlayerExpansion then wrap("GetMaxLevelForPlayerExpansion", function() return 60 end) end
if GetBindLocation then wrap("GetBindLocation", function() return RLFIX.bind or "Crossroads" end) end
if GetMoney then wrap("GetMoney", function() return 412345 end) end

local A, B = "a7c2e1", "3fb904"   -- account ids: Andy's WoW accounts #2 and #3
local function char(key, t)
	t.key, t.account, t.t = key, t.account or A, T0 - t.ago
	t.ago, t.faction, t.realm = nil, "Horde", nil
	t.first, t.surname = t.full:match("^(%S+)%s+(.+)$")
	t.name = t.first
	return t
end

-- Rested levels -> raw rested XP for a given xpMax.
local function lv(levels, xpMax) return math.floor(levels * xpMax) end

RestedLevelingDB = {
	version = 1, account = A, accountLabels = { [A] = "#2", [B] = "#3" },
	calib = { rate = 1.0, n = 3 }, opts = { style = RLFIX_STYLE or "auto", showGrey = true, minimap = { hide = false } },
	xpTable = { [22] = 23200, [21] = 21300, [19] = 17700, [17] = 14400, [15] = 11400, [12] = 7600, [6] = 2800 },
	hidden = {}, alertsOff = {},
	sync = { links = { Lebankken = true }, confirmed = { lebankken = B }, peers = { [B] = { name = "Lebankken", seen = T0 - 2 * D, lastSync = T0 - 2 * D, label = "#3" } } },
	chars = {
		-- Full for ~2 days in Brill's inn.
		["N:Le Nette@?"] = char("N:Le Nette@?", { full = "Le Nette", class = "MAGE", race = "Scourge", sex = 3, level = 22,
			xpMax = 23200, rested = lv(1.33, 23200), resting = true, restKind = "inn", zone = "Tirisfal Glades", subzone = "Brill",
			ranks = 3, ago = 4 * D + 2 * H, guild = "Pig and Whistle", wasted = 6 * H }),
		-- Full for ~9 hours in Thunder Bluff.
		["N:Le Beouf@?"] = char("N:Le Beouf@?", { full = "Le Beouf", class = "DRUID", race = "Tauren", sex = 2, level = 19,
			xpMax = 17700, rested = lv(1.12, 17700), resting = true, restKind = "city", zone = "Thunder Bluff", ranks = 2,
			ago = 3 * D + 11 * H }),
		-- 94% in an inn: yellow.
		["N:Le Dette@?"] = char("N:Le Dette@?", { full = "Le Dette", class = "WARLOCK", race = "Scourge", sex = 2, level = 21,
			xpMax = 21300, rested = lv(1.194, 21300), resting = true, restKind = "inn", zone = "The Barrens", subzone = "Crossroads",
			ranks = 3, ago = 2 * D + 7 * H }),
		-- 91% but parked outside: still yellow (fullness wins).
		["N:Amdo Moto@?"] = char("N:Amdo Moto@?", { full = "Amdo Moto", class = "ROGUE", race = "Troll", sex = 2, level = 17,
			xpMax = 14400, rested = lv(1.342, 14400), resting = false, restKind = "outside", zone = "Stonetalon Mountains",
			ranks = 1, ago = 2 * D }),
		-- Resting in Orgrimmar, 0.8 levels: orange.
		["N:Le Bankke@?"] = char("N:Le Bankke@?", { full = "Le Bankke", class = "WARRIOR", race = "Tauren", sex = 3, level = 12,
			xpMax = 7600, rested = lv(0.225, 7600), resting = true, restKind = "city", zone = "Orgrimmar", ranks = 0, ago = 3 * D + 20 * H }),
		-- Logged out in the wild: red, "park me".
		["N:Colonol Sunders@?"] = char("N:Colonol Sunders@?", { full = "Colonol Sunders", class = "HUNTER", race = "Troll", sex = 2,
			level = 15, xpMax = 11400, rested = lv(0.26, 11400), resting = false, restKind = "outside", zone = "Durotar", ago = 5 * D + 3 * H }),
		-- Account #3, synced two days ago: empty and outside.
		["N:Le Bankken@?"] = char("N:Le Bankken@?", { full = "Le Bankken", class = "WARRIOR", race = "Orc", sex = 2, level = 6,
			xpMax = 2800, rested = 0, resting = false, restKind = "outside", zone = "Durotar", subzone = "Razor Hill",
			account = B, src = "sync", via = B, syncedAt = T0 - 2 * D, ago = 2 * D + 1 * H }),
		-- The main, at the level cap: grey.
		["N:Le Jette@?"] = char("N:Le Jette@?", { full = "Le Jette", class = "WARRIOR", race = "Orc", sex = 2, level = 60,
			xpMax = 0, atMax = true, ago = 6 * D, ranks = 5 }),
	},
}
RestedLevelingDB.chars["N:Le Jette@?"].xpMax = 1   -- saved data needs a positive xpMax to be kept

-- Tidbits saved the last time each was logged in, and an hourly rest history (levels) for the card's sparkline.
local function history(c, startLevels, perHour, hours)
	c.history = {}
	for i = hours, 1, -1 do c.history[#c.history + 1] = { T0 - i * H, math.min(1.68, startLevels + perHour * (hours - i)) } end
end
local nette = RestedLevelingDB.chars["N:Le Nette@?"]
nette.played, nette.bind, nette.money = 3 * D + 4 * H + 12 * 60, "Brill", 1834512
nette.profs, nette.gearQ, nette.title = "Tailoring 145, Enchanting 120", "2 rare, 9 uncommon", nil
history(nette, 1.68, 0, 48)   -- full (cap 1.68 at Well Rested 3) for the whole 48 hours, as the roster says
local sunders = RestedLevelingDB.chars["N:Colonol Sunders@?"]
sunders.played, sunders.bind, sunders.money = D + 6 * H, "Razor Hill", 23400
sunders.profs, sunders.gearQ, sunders.guild = "Skinning 92, Leatherworking 88", "6 uncommon", "Pig and Whistle"
history(sunders, 0.2, 0.0016, 30)
local dette = RestedLevelingDB.chars["N:Le Dette@?"]
dette.played, dette.bind, dette.money, dette.profs = 2 * D + 19 * H, "Crossroads", 912300, "Herbalism 160, Alchemy 155"
if RLFIX_EMPTY then
	-- First run: only the account itself, nothing saved or synced yet.
	RestedLevelingDB = { version = 1, account = A, opts = { style = RLFIX_STYLE or "auto", minimap = { hide = false } } }
end
if RLFIX_CASE == "andy" then
	-- Andy's roster when he first ran v1: Le Jette, a level 46 gnome warrior, parked in the Feathermoon Stronghold inn
	-- five minutes ago with nothing banked yet, and her professions saved twice (the duplicate the card showed).
	RestedLevelingDB = { version = 1, account = A, accountLabels = { [A] = "#2" }, calib = { rate = 1.0, n = 1 },
		opts = { style = RLFIX_STYLE or "auto", showGrey = true, minimap = { hide = false } }, hidden = {}, alertsOff = {},
		chars = {
			["N:Le Jette@?"] = char("N:Le Jette@?", { full = "Le Jette", class = "WARRIOR", race = "Gnome", sex = 3, level = 46,
				xpMax = 80000, rested = 400, resting = true, restKind = "inn", zone = "Feralas", subzone = "Feathermoon Stronghold",
				ranks = 3, ago = 5 * 60, bind = "Feathermoon Stronghold", played = 5 * D + 15 * H, money = 63800,
				guild = "Exodar", gearQ = "5 rare, 11 uncommon",
				profs = "Blacksmithing 185, Blacksmithing 185, Mining 201, Mining 201, Cooking 216, Cooking 216, First Aid 276, First Aid 276, Fishing 183, Fishing 183, Riding 75" }),
		},
	}
end
if RLFIX_CASE == "v112" then
	-- Andy's roster as his 1.1.2 screenshot shows it (refs/ingame/andy_v112_main.png), plus a saved look (Le Beouf,
	-- a stand-in face) and Le Bankken on his linked account #3. `now` levels and "seen ... ago" are what the window
	-- shows; the saved rested value is worked back from them (5% of a level per 8 h resting, a quarter outside).
	local RATE = 0.05 / (8 * H)
	local function alt(key, t)
		local levels = t.now
		t.now = nil
		t.rested = math.max(0, math.floor((levels - RATE * (t.resting and 1 or 0.25) * t.ago) * t.xpMax))
		return char(key, t)
	end
	RestedLevelingDB = { version = 1, account = A, accountLabels = { [A] = "#2", [B] = "#3" }, calib = { rate = 1.0, n = 3 },
		opts = { style = RLFIX_STYLE or "auto", showGrey = true, minimap = { hide = false } }, hidden = {}, alertsOff = {},
		sync = { links = { ["Le Bankken"] = true }, confirmed = { ["le bankken"] = B },
			peers = { [B] = { name = "Le Bankken", seen = T0 - 3 * H, lastSync = T0 - 3 * H, label = "#3" } } },
		chars = {
			-- Full for 1d 17h: it hit 1.5 levels seven hours after logging out two days ago.
			["N:Le Dette@?"] = char("N:Le Dette@?", { full = "Le Dette", class = "WARLOCK", race = "Gnome", sex = 3, level = 6,
				xpMax = 2800, rested = math.floor((1.5 - RATE * 7 * H) * 2800), resting = true, restKind = "inn",
				zone = "Dun Morogh", subzone = "Thunderbrew Distillery", ago = 2 * D, bind = "Thunderbrew Distillery",
				played = 6 * H + 40 * 60, money = 1840, profs = "Tailoring 42" }),
			["N:Le Nette@?"] = alt("N:Le Nette@?", { full = "Le Nette", class = "MAGE", race = "Gnome", sex = 3, level = 6,
				xpMax = 2800, now = 0.315, resting = true, restKind = "inn", zone = "Dun Morogh",
				subzone = "Thunderbrew Distillery", ago = 2 * D + 2 * H, bind = "Thunderbrew Distillery", played = 5 * H,
				money = 950, profs = "Enchanting 31, Tailoring 40" }),
			["N:Jacques Hammer@?"] = alt("N:Jacques Hammer@?", { full = "Jacques Hammer", class = "SHAMAN", race = "Dwarf", sex = 2,
				level = 5, xpMax = 1900, now = 0.315, resting = false, restKind = "outside", zone = "Dun Morogh",
				subzone = "Anvilmar", ago = D + 3 * H }),
			["N:Le Jedde@?"] = alt("N:Le Jedde@?", { full = "Le Jedde", class = "PRIEST", race = "NightElf", sex = 3, level = 10,
				xpMax = 7600, now = 0.225, resting = true, restKind = "inn", zone = "Teldrassil", subzone = "Dolanaar",
				ago = D + 5 * H }),
			["N:Amdo Rhen@?"] = alt("N:Amdo Rhen@?", { full = "Amdo Rhen", class = "MAGE", race = "Gnome", sex = 3, level = 7,
				xpMax = 3600, now = 0.21, resting = true, restKind = "inn", zone = "Teldrassil", subzone = "Dolanaar",
				ago = D + 1 * H }),
			["N:Le Beouf@?"] = alt("N:Le Beouf@?", { full = "Le Beouf", class = "DRUID", race = "Tauren", sex = 2, level = 11,
				xpMax = 8800, now = 0.135, resting = true, restKind = "city", zone = "Thunder Bluff", ago = 23 * H,
				bind = "Thunder Bluff", played = 11 * H, money = 4120, profs = "Herbalism 64" }),
			-- On the linked account #3, synced three hours ago: nearly full in an inn.
			["N:Le Bankken@?"] = alt("N:Le Bankken@?", { full = "Le Bankken", class = "WARRIOR", race = "Human", sex = 2,
				level = 8, xpMax = 5000, now = 1.38, resting = true, restKind = "inn", zone = "Elwynn Forest", subzone = "Goldshire",
				account = B, src = "sync", via = B, syncedAt = T0 - 3 * H, ago = 3 * D }),
			["N:Le Jette@?"] = char("N:Le Jette@?", { full = "Le Jette", class = "WARRIOR", race = "Gnome", sex = 3, level = 48,
				xpMax = 93800, rested = 260, resting = false, restKind = "outside", zone = "Feralas", ranks = 3, ago = 20 * 60,
				bind = "Feathermoon Stronghold", played = 9 * D + 2 * H, money = 638000, guild = "Exodar",
				profs = "Blacksmithing 185, Mining 201" }),
		},
	}
end
if RLFIX_CASE == "many" or RLFIX_CASE == "few" then
	-- 1.3.1 (ILL-1299 follow-up, refs/ingame/andy_v130_main.png): Andy's roster as it grows. "many": Le Dette full on top
	-- and twelve characters under her, more than the five rows show, so the list scrolls. "few": the first three only
	-- (the hero and two rows), so three of the five slots stay blank. `now` is the levels banked now, as in v112.
	local RATE = 0.05 / (8 * H)
	local function alt(full, class, race, sex, level, xpMax, now, where, ago, extra)
		local resting = where[1] ~= "outside"
		local t = { full = full, class = class, race = race, sex = sex, level = level, xpMax = xpMax, resting = resting,
			restKind = where[1], zone = where[2], subzone = where[3], ago = ago }
		t.rested = math.max(0, math.floor((now - RATE * (resting and 1 or 0.25) * ago) * xpMax))
		for k, v in pairs(extra or {}) do t[k] = v end
		return char("N:" .. full .. "@?", t)
	end
	local inn = { "inn", "Dun Morogh", "Thunderbrew Distillery" }
	local dol = { "inn", "Teldrassil", "Dolanaar" }
	local tb = { "city", "Thunder Bluff" }
	local list = {
		alt("Le Dette", "WARLOCK", "Gnome", 3, 6, 2800, 1.5, inn, 2 * D, { rested = math.floor((1.5 - RATE * 7 * H) * 2800) }),
		alt("Le Nette", "MAGE", "Gnome", 3, 6, 2800, 0.62, inn, 2 * D + 2 * H),
		alt("Le Jedde", "PRIEST", "NightElf", 3, 10, 7600, 0.51, dol, D + 5 * H),
		alt("Jacques Hammer", "SHAMAN", "Dwarf", 2, 5, 1900, 0.42, { "outside", "Dun Morogh", "Anvilmar" }, D + 3 * H),
		alt("Amdo Rhen", "MAGE", "Gnome", 3, 7, 3600, 0.38, dol, D + 1 * H),
		alt("Le Beouf", "DRUID", "Tauren", 2, 11, 8800, 0.33, tb, 23 * H),
		alt("Le Bankken", "WARRIOR", "Human", 2, 8, 5000, 0.30, { "inn", "Elwynn Forest", "Goldshire" }, 3 * D,
			{ account = B, src = "sync", via = B, syncedAt = T0 - 3 * H }),
		alt("Le Hette", "HUNTER", "Dwarf", 3, 9, 6100, 0.27, inn, D + 9 * H),
		alt("Moto Rhen", "ROGUE", "Gnome", 2, 12, 9400, 0.24, { "city", "Ironforge" }, 20 * H),
		alt("Le Zette", "PALADIN", "Human", 3, 14, 12400, 0.21, { "inn", "Westfall", "Sentinel Hill" }, 18 * H),
		alt("Dette Rhen", "WARLOCK", "Human", 3, 8, 5000, 0.17, { "outside", "Elwynn Forest", "Fargodeep Mine" }, 15 * H),
		alt("Le Mette", "PRIEST", "Dwarf", 3, 6, 2800, 0.12, inn, 9 * H),
		alt("Le Kette", "DRUID", "NightElf", 3, 5, 1900, 0.06, dol, 4 * H),
	}
	if RLFIX_CASE == "few" then for i = #list, 4, -1 do list[i] = nil end end
	local chars = {}
	for _, c in ipairs(list) do chars[c.key] = c end
	chars["N:Le Jette@?"] = char("N:Le Jette@?", { full = "Le Jette", class = "WARRIOR", race = "Gnome", sex = 3, level = 48,
		xpMax = 93800, rested = 260, resting = false, restKind = "outside", zone = "Feralas", ranks = 3, ago = 20 * 60 })
	RestedLevelingDB = { version = 1, account = A, accountLabels = { [A] = "#2", [B] = "#3" }, calib = { rate = 1.0, n = 3 },
		opts = { style = RLFIX_STYLE or "auto", showGrey = true, minimap = { hide = false } }, hidden = {}, alertsOff = {},
		sync = { links = { ["Le Bankken"] = true }, confirmed = { ["le bankken"] = B },
			peers = { [B] = { name = "Le Bankken", seen = T0 - 3 * H, lastSync = T0 - 3 * H, label = "#3" } } },
		chars = chars }
end
if RLFIX_CASE == "t142" or RLFIX_CASE == "t142two" or RLFIX_CASE == "t142cap" or RLFIX_CASE == "x150" then
	-- 1.4.2 timeline (ILL-1299 follow-up). "t142": Andy's 1.4.1 timeline screenshot: Le Beouf 79% (full in about 2d 1h),
	-- Le Jedde 76% (2d 8h), Le Jette, Le Nette and Le Pette about 20% (8 days), Jacques Hammer logged out in
	-- the wild. "t142two": two characters, both full inside three days. "t142cap": a learned slower rate (0.75), so a
	-- fresh alt takes 13 days and runs past the 12-day cap; one already full. `pct` is how full each is now (cap 1.5).
	local RATE = 0.05 / (8 * H)
	local rate = RLFIX_CASE == "t142cap" and 0.75 or 1
	local function alt(full, class, race, sex, level, xpMax, pct, where, ago)
		local resting = where[1] ~= "outside"
		local t = { full = full, class = class, race = race, sex = sex, level = level, xpMax = xpMax, resting = resting,
			restKind = where[1], zone = where[2], subzone = where[3], ago = ago }
		t.rested = math.max(0, math.floor((pct * 1.5 - RATE * rate * (resting and 1 or 0.25) * ago) * xpMax))
		return char("N:" .. full .. "@?", t)
	end
	local inn = { "inn", "Dun Morogh", "Thunderbrew Distillery" }
	local dol = { "inn", "Teldrassil", "Dolanaar" }
	local beouf = alt("Le Beouf", "DRUID", "Tauren", 2, 11, 8800, 0.79, { "city", "Thunder Bluff" }, 5 * H)
	local jette = { "inn", "Feralas", "Feathermoon Stronghold" }
	local list = {   -- Andy's screenshot
		beouf,
		alt("Le Jedde", "PRIEST", "NightElf", 3, 10, 7600, 0.76, dol, 9 * H),
		alt("Le Jette", "WARRIOR", "Gnome", 3, 48, 93800, 0.22, jette, 2 * H),
		alt("Le Nette", "MAGE", "Gnome", 3, 6, 2800, 0.20, inn, 6 * H),
		alt("Le Pette", "PALADIN", "Dwarf", 3, 9, 6100, 0.19, inn, 4 * H),
		alt("Jacques Hammer", "SHAMAN", "Dwarf", 2, 5, 1900, 0.31, { "outside", "Dun Morogh", "Anvilmar" }, D + 3 * H),
	}
	if RLFIX_CASE == "t142two" then
		list = { beouf, alt("Le Jette", "WARRIOR", "Gnome", 3, 48, 93800, 0.85, jette, 2 * H) }
	elseif RLFIX_CASE == "t142cap" then   -- five lanes, so the one past the cap is in view
		local dette = alt("Le Dette", "WARLOCK", "Gnome", 3, 6, 2800, 1, inn, 2 * D)
		dette.rested = 2800 * 2
		list = { dette, beouf, list[4], alt("Le Kette", "DRUID", "NightElf", 3, 5, 1900, 0, dol, 30 * 60), list[6] }
	end
	local chars = {}
	for _, c in ipairs(list) do chars[c.key] = c end
	RestedLevelingDB = { version = 1, account = A, accountLabels = { [A] = "#2" }, calib = { rate = rate, n = 3 },
		opts = { style = RLFIX_STYLE or "auto", showGrey = true, minimap = { hide = false }, view = "timeline" },
		hidden = {}, alertsOff = {}, chars = chars }
end
if RLFIX_CASE == "look" or RLFIX_CASE == "v112" then
	-- Saved looks (ILL-1279): Le Nette and Le Beouf each saved one. The sim has no screenshots and draws no 3D model,
	-- so each "screenshot" is a stand-in made the way the capture stage lays out (look_*.tga, 960x540: the stage's
	-- dark #0B0908 backdrop with a stock race portrait in the centred model square, at half the 1920x1080 size; the
	-- texcoords are fractions, so the size does not matter). Texture:SetTexture is redirected for those two names only.
	local box = { l = 0.3667, r = 0.6333, t = 0.263, b = 0.737 }
	local function look(file, ago)
		local t = { file = file, at = T0 - ago, asked = T0 - ago - 1 }
		for k, v in pairs(box) do t[k] = v end
		return t
	end
	if RLFIX_CASE == "look" then RestedLevelingDB.chars["N:Le Nette@?"].look = look("WoWScrnShot_112026_211430.tga", 4 * D + 2 * H) end
	RestedLevelingDB.chars["N:Le Beouf@?"].look = look("WoWScrnShot_112026_174502.tga", 3 * D + 11 * H)
	local FIX = "Interface\\AddOns\\!RLSimFixture\\"
	local stand = { ["WoWScrnShot_112026_211430.tga"] = FIX .. "look_nette.tga", ["WoWScrnShot_112026_174502.tga"] = FIX .. "look_beouf.tga" }
	local idx = getmetatable(UIParent:CreateTexture()).__index
	local set = idx.SetTexture
	local fileID = idx.GetTextureFileID
	idx.SetTexture = function(self, file, ...)
		local name = type(file) == "string" and file:match("^Screenshots\\(WoWScrnShot_[%d_]+%.tga)$")
		self.rlStand = name and stand[name] and true or nil
		return set(self, (name and stand[name]) or file, ...)
	end
	-- The sim gives a loose .tga no file ID; in game the screenshot has one (-18422 in the ILL-1276 probe), and
	-- SaveLook draws a look only when it does. Only the two stand-ins get one here.
	idx.GetTextureFileID = function(self, ...)
		if self.rlStand then return -18422 end
		return fileID and fileID(self, ...)
	end
end
if RLFIX_CASE == "x150" then
	-- 1.5 XP buffs (ILL-1299 follow-up): the t142 roster (its timeline runs from Tue 24 Nov into December), plus the
	-- player's helpful auras from RLXP, which scenes fill and then fire UNIT_AURA: { id, name, icon, duration, expires
	-- (GetTime), desc }. A Cozy Sleeping Bag in the bags, off cooldown. Only these game reads are replaced.
	RLXP = {}
	local auras, spell = C_UnitAuras, C_Spell
	local byIndex, desc = auras.GetAuraDataByIndex, spell and spell.GetSpellDescription
	auras.GetAuraDataByIndex = function(unit, i, filter)
		if unit == "player" and filter == "HELPFUL" then
			local a = RLXP[i]
			return a and { spellId = a.id, name = a.name, icon = a.icon, duration = a.duration, expirationTime = a.expires } or nil
		end
		return byIndex(unit, i, filter)
	end
	local byID = auras.GetPlayerAuraBySpellID
	auras.GetPlayerAuraBySpellID = function(id)
		for _, a in ipairs(RLXP) do
			if a.id == id then return { spellId = a.id, name = a.name, duration = a.duration, expirationTime = a.expires } end
		end
		return byID and byID(id)
	end
	if spell then
		spell.GetSpellDescription = function(id)
			for _, a in ipairs(RLXP) do if a.id == id and a.desc then return a.desc end end
			return desc and desc(id)
		end
	end
	if C_Container then
		C_Container.GetContainerNumSlots = function(bag) return bag == 0 and 1 or 0 end
		C_Container.GetContainerItemID = function(bag, slot) return (bag == 0 and slot == 1) and 211527 or nil end
		C_Container.GetItemCooldown = function() return 0, 0, 1 end
	end
	if C_Item then C_Item.GetItemNameByID = function(id) return id == 211527 and "Cozy Sleeping Bag" or nil end end
	-- Scenes call this: a 5% feast with 1h 12m left and the bag's 3% Well-Rested with 1h 41m left.
	function RLBuffs()
		local now = GetTime()
		RLXP[1] = { id = 900001, name = "Hearty Feast", icon = "Interface\\Icons\\Spell_Misc_Food", duration = 3600,
			expires = now + 72 * 60 + 20, desc = "Experience gained from killing monsters increased by 5% for 1 hour." }
		RLXP[2] = { id = 429959, name = "Well-Rested", icon = "Interface\\Icons\\INV_Misc_Bag_08", duration = 7200,
			expires = now + 101 * 60 + 20, desc = "Experience gained increased by 3%." }
		FireEvent("UNIT_AURA", "player")
	end
end
